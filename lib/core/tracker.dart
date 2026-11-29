import 'dart:math' as math;
import 'dart:ui' show Offset;

import '../data/plants.dart';

/// قواعد قرار فتح كارت النبتة. القيم مبدئية وهتتظبط بعد اختبار الدقة في المعهد.
class TrackerConfig {
  const TrackerConfig({
    this.holdMs = 2500,
    this.openRadius = 6,
    this.maxOpenRadius = 8,
    this.margin = 2.5,
    this.nearRadius = 15,
    this.unlockDist = 8,
    this.windowMs = 3000,
    this.stillWindowMs = 2000,
    this.stillSpeed = .7,
  });

  /// لازم الزائر يفضل واقف جنب نفس النبتة المدة دي قبل ما الكارت يفتح.
  final int holdMs;

  /// أقصى مسافة (متر) للفتح الأوتوماتيك. بتكبر مع ضعف الدقة لحد [maxOpenRadius].
  final double openRadius, maxOpenRadius;

  /// لازم أقرب نبتة تبقى أقرب من التانية بالفرق ده، غير كده نعرض أقرب ٣.
  final double margin;

  /// تحت المسافة دي نعرض "إنت قريب من".
  final double nearRadius;

  /// النبتة اللي الزائر قفل كارتها متفتحش تاني غير لما يبعد عنها المسافة دي.
  final double unlockDist;

  /// متوسط قرايات آخر كام ملي ثانية.
  final int windowMs;

  /// الزائر "واقف" لو سرعته في آخر [stillWindowMs] أقل من [stillSpeed] متر/ثانية.
  final int stillWindowMs;
  final double stillSpeed;
}

/// قراية موقع واحدة بالمتر على خريطة المعرض.
class Fix {
  const Fix(this.pos, this.accuracy, this.timeMs);
  final Offset pos;
  final double accuracy;
  final int timeMs;
}

enum TourPhase { locating, walking, near, locking }

class Nearby {
  const Nearby(this.plant, this.distance, this.pos);
  final Plant plant;
  final double distance;
  final Offset pos;
}

class TourStatus {
  const TourStatus(this.phase, {this.nearby = const [], this.holdLeftMs = 0});
  final TourPhase phase;

  /// النباتات مترتبة من الأقرب للأبعد.
  final List<Nearby> nearby;

  /// في حالة [TourPhase.locking]: فاضل قد إيه والكارت يفتح.
  final int holdLeftMs;

  Nearby? get nearest => nearby.isEmpty ? null : nearby.first;
}

/// بيحوّل قرايات الموقع لقرار: الزائر ماشي، ولا قريب من كذا نبتة، ولا واقف جنب نبتة.
/// مفيهوش أي حاجة خاصة بالـ GPS أو الواجهة، علشان يتختبر لوحده.
class Tracker {
  Tracker({required this.positions, this.cfg = const TrackerConfig(), this.onOpen});

  /// مكان كل نبتة بالمتر (id -> مكان).
  Map<String, Offset> positions;
  final TrackerConfig cfg;

  /// بيتنادى لما القرار يبقى "افتح كارت النبتة دي".
  void Function(String plantId)? onOpen;

  final List<Fix> _fixes = [];
  final List<({Offset pos, int t})> _track = [];
  final Set<String> _suppressed = {};
  String? _candidate;
  int _candidateSince = 0;
  String? _openId;
  int _lastT = 0;

  Offset? position;
  double? accuracy;
  TourStatus status = const TourStatus(TourPhase.locating);

  void reset() {
    _fixes.clear();
    _track.clear();
    _suppressed.clear();
    _candidate = null;
    _openId = null;
    position = null;
    accuracy = null;
    status = const TourStatus(TourPhase.locating);
  }

  void addFix(Fix f) {
    _lastT = f.timeMs;
    _fixes
      ..add(f)
      ..removeWhere((v) => f.timeMs - v.timeMs > cfg.windowMs);

    // متوسط مرجّح: القراية الأدق ليها وزن أكبر
    double sw = 0, sx = 0, sy = 0;
    for (final v in _fixes) {
      final w = 1 / math.pow(math.max(1, v.accuracy), 2);
      sw += w;
      sx += v.pos.dx * w;
      sy += v.pos.dy * w;
    }
    position = Offset(sx / sw, sy / sw);
    final accs = _fixes.map((v) => v.accuracy).toList()..sort();
    accuracy = accs[accs.length ~/ 2];

    _track
      ..add((pos: position!, t: f.timeMs))
      ..removeWhere((v) => f.timeMs - v.t > cfg.stillWindowMs);
    evaluate();
  }

  bool get isStanding {
    if (_track.length < 2) return true;
    final a = _track.first, b = _track.last;
    final dt = (b.t - a.t) / 1000;
    return dt < .5 || (b.pos - a.pos).distance / dt < cfg.stillSpeed;
  }

  /// الكارت اتفتح (أوتوماتيك أو بلمسة).
  void opened(String id) {
    _openId = id;
    _candidate = null;
  }

  /// الزائر قفل الكارت: متفتحهوش تاني غير لما يبعد عنها.
  void closed(String id) {
    if (_openId == id) _openId = null;
    _suppressed.add(id);
    evaluate();
  }

  void evaluate() {
    final pos = position;
    if (pos == null) {
      status = const TourStatus(TourPhase.locating);
      return;
    }
    final list = [
      for (final e in positions.entries)
        if (plantsById[e.key] case final p?) Nearby(p, (e.value - pos).distance, e.value),
    ]..sort((a, b) => a.distance.compareTo(b.distance));
    if (list.isEmpty) {
      status = const TourStatus(TourPhase.walking);
      return;
    }

    _suppressed.removeWhere((id) {
      final n = list.where((l) => l.plant.id == id).firstOrNull;
      return n == null || n.distance > cfg.unlockDist;
    });

    final a = list.first;
    final b = list.length > 1 ? list[1] : null;
    final openR = math.max(cfg.openRadius, math.min(accuracy ?? 0, cfg.maxOpenRadius));
    final clear = b == null || b.distance - a.distance >= cfg.margin;

    if (_openId == null && a.distance <= openR && clear && !_suppressed.contains(a.plant.id)) {
      // العدّاد بيبدأ من لحظة ما الزائر يقف جنب النبتة، ويتصفّر لو اتحرك
      if (!isStanding) {
        _candidate = null;
      } else {
        if (_candidate != a.plant.id) {
          _candidate = a.plant.id;
          _candidateSince = _lastT;
        }
        final left = cfg.holdMs - (_lastT - _candidateSince);
        if (left <= 0) {
          status = TourStatus(TourPhase.locking, nearby: list);
          opened(a.plant.id);
          onOpen?.call(a.plant.id);
          return;
        }
        status = TourStatus(TourPhase.locking, nearby: list, holdLeftMs: left);
        return;
      }
    } else {
      _candidate = null;
    }

    status = TourStatus(a.distance <= cfg.nearRadius ? TourPhase.near : TourPhase.walking, nearby: list);
  }
}
