import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../data/plants.dart';
import 'store.dart';
import 'tracker.dart';

enum TourMode { none, gps, demo }

/// ليه الجولة الحقيقية مش شغالة.
enum TourProblem { none, serviceOff, denied, deniedForever }

/// خريطة المعرض بالمتر: الأحواض ومكان كل نبتة.
class MapWorld {
  const MapWorld({required this.width, required this.height, required this.zoneRects, required this.positions, required this.demo});
  final double width, height;
  final Map<Zone, ({double x, double y, double w, double h})> zoneRects;
  final Map<String, Offset> positions;
  final bool demo;
}

/// بيحوّل خط العرض والطول لمتر حوالين نقطة أصل (كفاية جدًا لمساحة معرض).
class _Projector {
  _Projector(this.lat0, this.lng0) : kx = 111320 * math.cos(lat0 * math.pi / 180);
  final double lat0, lng0, kx;
  static const ky = 110540.0;
  Offset toLocal(double lat, double lng) => Offset((lng - lng0) * kx, -(lat - lat0) * ky);
}

/// بيشغّل مصدر الموقع (GPS أو عرض تجريبي) ويغذّي [Tracker]، والواجهة بتسمع له.
class TourController extends ChangeNotifier {
  TourController(this.store) {
    tracker = Tracker(positions: const {}, onOpen: _openRequests.add);
  }

  final AppStore store;
  late final Tracker tracker;

  TourMode mode = TourMode.none;
  TourProblem problem = TourProblem.none;
  String? demoMessage;
  MapWorld? world;

  /// النبتة اللي بتتلوّن على الخريطة شوية بعد "مكانها على الخريطة".
  String? flashId;

  // العرض التجريبي
  Offset truth = const Offset(30.5, 39);
  Offset? target;
  double noise = 3;
  static const walkSpeed = 3.0; // متر/ثانية

  Timer? _moveTimer, _emitTimer, _flashTimer;
  StreamSubscription<Position>? _gpsSub;
  _Projector? _proj;
  Offset _shift = Offset.zero;
  final _rand = math.Random();
  final _clock = Stopwatch()..start();
  final _openRequests = StreamController<String>.broadcast();

  /// بيطلّع id النبتة كل ما القرار يبقى "افتح الكارت".
  Stream<String> get openRequests => _openRequests.stream;

  TourStatus get status => tracker.status;
  Offset? get position => tracker.position;
  double? get accuracy => tracker.accuracy;
  bool get hasRealLocations => plants.any((p) => store.geoOf(p) != null);

  int get _now => _clock.elapsedMilliseconds;

  void _stop() {
    _moveTimer?.cancel();
    _emitTimer?.cancel();
    _gpsSub?.cancel();
    _gpsSub = null;
  }

  // ---------------- العرض التجريبي ----------------
  void startDemo([String? message]) {
    _stop();
    mode = TourMode.demo;
    problem = TourProblem.none;
    demoMessage = message ?? 'عرض تجريبي: دوس على أي مكان في الخريطة علشان تمشي له.';
    world = MapWorld(
      width: 60,
      height: 41,
      demo: true,
      zoneRects: {for (final z in zones) z: (x: z.x, y: z.y, w: z.w, h: z.h)},
      positions: {for (final p in plants) p.id: p.demoPos},
    );
    tracker
      ..positions = world!.positions
      ..reset();
    truth = const Offset(30.5, 39);
    target = null;
    var last = _now;
    _moveTimer = Timer.periodic(const Duration(milliseconds: 40), (_) {
      final now = _now, dt = (now - last) / 1000;
      last = now;
      final t = target;
      if (t == null) return;
      final d = (t - truth).distance, step = walkSpeed * dt;
      if (d <= step) {
        truth = t;
        target = null;
      } else {
        truth += (t - truth) / d * step;
      }
      notifyListeners();
    });
    _emitDemoFix();
    _emitTimer = Timer.periodic(const Duration(milliseconds: 250), (_) => _emitDemoFix());
    notifyListeners();
  }

  // خطأ الـ GPS في الحقيقة بيتحرك ببطء مش بينط كل قراية
  Offset _err = Offset.zero;

  double _gauss() => math.sqrt(-2 * math.log(1 - _rand.nextDouble())) * math.cos(2 * math.pi * _rand.nextDouble());

  void _emitDemoFix() {
    const a = .94; // ≈ ٤ ثواني مع قراية كل ربع ثانية
    _err = _err * a + Offset(_gauss(), _gauss()) * (noise * .6 * math.sqrt(1 - a * a));
    final speed = (target == null ? 0.0 : walkSpeed) + _gauss().abs() * .15;
    tracker.addFix(Fix(truth + _err, noise * 1.4 + 1.5, _now, speed: speed));
    notifyListeners();
  }

  /// في العرض التجريبي: الزائر يمشي للنقطة دي.
  void walkTo(Offset p) {
    if (mode != TourMode.demo || world == null) return;
    target = Offset(p.dx.clamp(0, world!.width), p.dy.clamp(0, world!.height));
    notifyListeners();
  }

  void setNoise(double v) {
    noise = v;
    notifyListeners();
  }

  // ---------------- الجولة الحقيقية ----------------
  bool get gpsRunning => mode == TourMode.gps && problem == TourProblem.none;

  /// لو الإذن متاح من قبل، نبدأ نحدد المكان من غير ما نسأل الزائر.
  Future<void> warmUp() async {
    if (!hasRealLocations || mode != TourMode.none) return;
    try {
      final perm = await Geolocator.checkPermission();
      if (mode == TourMode.none && (perm == LocationPermission.always || perm == LocationPermission.whileInUse)) {
        await startGps();
      }
    } catch (_) {}
  }

  bool _speedSeen = false;

  void _addPosition(Position p) {
    final v = _proj!.toLocal(p.latitude, p.longitude) - _shift;
    // iOS بيبعت -1 لما السرعة مش معروفة
    // المتصفح بيبعت صفر لما مش عارف السرعة، فمنصدقهاش غير لو قاس سرعة فعلًا قبل كده
    if (p.speed > 0) _speedSeen = true;
    final ok = p.speed >= 0 && (p.speedAccuracy <= 0 || p.speedAccuracy < 1.5) && (!kIsWeb || _speedSeen);
    tracker.addFix(Fix(v, p.accuracy, _now, speed: ok ? p.speed : null));
    notifyListeners();
  }

  Future<void> startGps() async {
    if (!hasRealLocations) {
      startDemo('أماكن النباتات الحقيقية لسه متسجلتش، فده عرض تجريبي. دوس على الخريطة علشان تمشي.');
      return;
    }
    _stop();
    mode = TourMode.gps;
    tracker.reset();
    _buildGpsWorld();
    notifyListeners();

    if (!await Geolocator.isLocationServiceEnabled()) {
      problem = TourProblem.serviceOff;
      notifyListeners();
      return;
    }
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      problem = perm == LocationPermission.deniedForever ? TourProblem.deniedForever : TourProblem.denied;
      notifyListeners();
      return;
    }
    problem = TourProblem.none;
    notifyListeners();
    // آخر مكان معروف بيظهر فورًا لحد ما أول قراية جديدة توصل
    if (!kIsWeb) {
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null && DateTime.now().difference(last.timestamp).inSeconds < 20 && mode == TourMode.gps) {
          _addPosition(last);
        }
      } catch (_) {}
    }
    if (mode != TourMode.gps) return;
    _gpsSub = Geolocator.getPositionStream(locationSettings: _settings()).listen(_addPosition, onError: (_) {
      problem = TourProblem.serviceOff;
      notifyListeners();
    });
  }

  static LocationSettings _settings() => switch (defaultTargetPlatform) {
        TargetPlatform.android => AndroidSettings(
            accuracy: LocationAccuracy.best, distanceFilter: 0, intervalDuration: const Duration(milliseconds: 500)),
        TargetPlatform.iOS => AppleSettings(
            accuracy: LocationAccuracy.best,
            distanceFilter: 0,
            activityType: ActivityType.fitness,
            pauseLocationUpdatesAutomatically: false),
        _ => const LocationSettings(accuracy: LocationAccuracy.best, distanceFilter: 0),
      };

  void _buildGpsWorld() {
    final geos = {for (final p in plants) p.id: ?store.geoOf(p)};
    final lat0 = geos.values.map((g) => g.lat).reduce((a, b) => a + b) / geos.length;
    final lng0 = geos.values.map((g) => g.lng).reduce((a, b) => a + b) / geos.length;
    _proj = _Projector(lat0, lng0);
    final local = geos.map((k, g) => MapEntry(k, _proj!.toLocal(g.lat, g.lng)));
    const pad = 8.0;
    final minX = local.values.map((v) => v.dx).reduce(math.min) - pad;
    final minY = local.values.map((v) => v.dy).reduce(math.min) - pad;
    final maxX = local.values.map((v) => v.dx).reduce(math.max) + pad;
    final maxY = local.values.map((v) => v.dy).reduce(math.max) + pad;
    _shift = Offset(minX, minY);
    final positions = local.map((k, v) => MapEntry(k, v - _shift));
    final rects = <Zone, ({double x, double y, double w, double h})>{};
    for (final z in zones) {
      final pts = [for (final p in plants) if (p.zone == z.id) ?positions[p.id]];
      if (pts.isEmpty) continue;
      final x0 = pts.map((v) => v.dx).reduce(math.min) - 3, y0 = pts.map((v) => v.dy).reduce(math.min) - 5;
      rects[z] = (
        x: x0,
        y: y0,
        w: pts.map((v) => v.dx).reduce(math.max) + 3 - x0,
        h: pts.map((v) => v.dy).reduce(math.max) + 3 - y0,
      );
    }
    world = MapWorld(width: maxX - minX, height: maxY - minY, zoneRects: rects, positions: positions, demo: false);
    tracker.positions = positions;
  }

  // ---------------- الكارت ----------------
  /// الزائر فتح كارت بنفسه (لمسة على دبوس أو كارت).
  void openedManually(String id) => tracker.opened(id);

  void closed(String id) {
    tracker.closed(id);
    notifyListeners();
  }

  void flash(String id) {
    flashId = id;
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(seconds: 4), () {
      flashId = null;
      notifyListeners();
    });
    notifyListeners();
  }

  @override
  void dispose() {
    _stop();
    _flashTimer?.cancel();
    _openRequests.close();
    super.dispose();
  }
}
