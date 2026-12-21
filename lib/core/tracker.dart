import 'dart:math' as math;
import 'dart:ui' show Offset;

import '../data/plants.dart';

/// قواعد قرار فتح كارت النبتة. القيم مبدئية وهتتظبط بعد اختبار الدقة في المعهد.
class TrackerConfig {
  const TrackerConfig({
    this.holdMs = 1500,
    this.openRadius = 6,
    this.maxOpenRadius = 8,
    this.margin = 2.5,
    this.nearRadius = 15,
    this.unlockDist = 8,
    this.windowMs = 2500,
    this.walkWindowMs = 1000,
    this.standWindowMs = 3000,
    this.stillWindowMs = 2000,
    this.speedWindowMs = 600,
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

  /// متوسط قرايات آخر كام ملي ثانية (لو الموبايل مبيدّيش السرعة).
  final int windowMs;

  /// لو السرعة معروفة: وهو ماشي نستخدم آخر قرايات بس علشان النقطة تلحقه،
  /// ووهو واقف نستخدم مدة أطول علشان المكان يثبت.
  final int walkWindowMs, standWindowMs;

  /// الزائر "واقف" لو سرعته في آخر [stillWindowMs] أقل من [stillSpeed] متر/ثانية.
  final int stillWindowMs;
  final double stillSpeed;

  /// لو الـ GPS بيقيس السرعة: متوسطها في آخر المدة دي.
  final int speedWindowMs;
}

/// قراية موقع واحدة بالمتر على خريطة المعرض.
class Fix {
  const Fix(this.pos, this.accuracy, this.timeMs, {this.speed});
  final Offset pos;
  final double accuracy;
  final int timeMs;

  /// السرعة اللي الـ GPS بيقيسها (متر/ثانية)، أدق بكتير من حسابها من فرق الأماكن.
  final double? speed;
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
    final keep = math.max(cfg.windowMs, math.max(cfg.standWindowMs, cfg.stillWindowMs));
    _fixes
      ..add(f)
      ..removeWhere((v) => f.timeMs - v.timeMs > keep);

    final speed = _measuredSpeed;
    var win = speed == null ? cfg.windowMs : (speed < cfg.stillSpeed ? cfg.standWindowMs : cfg.walkWindowMs);
    if (speed != null && speed < cfg.stillSpeed) {
      // واقف: نحسب من القرايات اللي من ساعة ما وقف بس، مش وهو لسه ماشي
      for (final v in _fixes.reversed) {
        if ((v.speed ?? 0) >= cfg.stillSpeed) {
          win = math.max(0, math.min(win, f.timeMs - v.timeMs - 1));
          break;
        }
      }
    }

    // متوسط مرجّح: القراية الأدق ليها وزن أكبر
    double sw = 0, sx = 0, sy = 0;
    for (final v in _fixes) {
      if (f.timeMs - v.timeMs > win) continue;
      final w = 1 / math.pow(math.max(1, v.accuracy), 2);
      sw += w;
      sx += v.pos.dx * w;
      sy += v.pos.dy * w;
    }
    position = Offset(sx / sw, sy / sw);
    final accs = [for (final v in _fixes) if (f.timeMs - v.timeMs <= win) v.accuracy]..sort();
    accuracy = accs[accs.length ~/ 2];

    _track
      ..add((pos: position!, t: f.timeMs))
      ..removeWhere((v) => f.timeMs - v.t > cfg.stillWindowMs);
    evaluate();
  }

  /// متوسط السرعة اللي الـ GPS قاسها في آخر [TrackerConfig.speedWindowMs]، لو متاحة.
  double? get _measuredSpeed {
    final v = [
      for (final x in _fixes)
        if (_lastT - x.timeMs <= cfg.speedWindowMs && x.speed != null && x.speed! >= 0) x.speed!
    ];
    return v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
  }

  bool get isStanding {
    final speed = _measuredSpeed;
    if (speed != null) return speed < cfg.stillSpeed;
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
