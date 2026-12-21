import 'package:flutter_test/flutter_test.dart';
import 'package:nabta/core/tracker.dart';

/// بيمشّي زائر وهمي ويرجّع النباتات اللي الكارت بتاعها اتفتح.
class _Walk {
  _Walk(Map<String, Offset> positions) {
    tracker = Tracker(positions: positions, onOpen: opened.add);
  }
  late final Tracker tracker;
  final opened = <String>[];
  int t = 0;
  Offset at = Offset.zero;

  /// قراية كل نص ثانية.
  void stand(Offset p, int ms, {double acc = 3}) {
    at = p;
    for (var i = 0; i < ms ~/ 500; i++) {
      t += 500;
      tracker.addFix(Fix(at, acc, t));
    }
  }

  void walk(Offset to, {double speed = 1.3, double acc = 3}) {
    final from = at, steps = ((to - from).distance / (speed * .5)).ceil();
    for (var i = 1; i <= steps; i++) {
      t += 500;
      at = Offset.lerp(from, to, i / steps)!;
      tracker.addFix(Fix(at, acc, t));
    }
  }
}

void main() {
  const plants = {'mint': Offset(10, 10), 'basil': Offset(30, 10), 'thyme': Offset(32, 12)};

  test('الوقوف جنب نبتة بيفتح الكارت بعد ما الزائر يقف شوية', () {
    final w = _Walk(plants)..stand(const Offset(10, 40), 2000);
    expect(w.tracker.status.phase, TourPhase.walking);
    w.walk(const Offset(11, 10));
    expect(w.opened, isEmpty, reason: 'لسه واصل حالًا');
    w.stand(const Offset(11, 10), 1000);
    expect(w.opened, isEmpty, reason: 'لسه مكملش مدة الوقوف');
    w.stand(const Offset(11, 10), 6000);
    expect(w.opened, ['mint']);
  });

  test('المشي جنب نبتة من غير وقوف مبيفتحش الكارت', () {
    final w = _Walk(plants)
      ..stand(const Offset(0, 11), 1000)
      ..walk(const Offset(22, 11));
    expect(w.opened, isEmpty);
  });

  test('نبتتين على نفس المسافة تقريبًا: يعرض أقرب ٣ وميفتحش', () {
    final w = _Walk(plants)..stand(const Offset(31, 11), 5000);
    expect(w.opened, isEmpty);
    expect(w.tracker.status.phase, TourPhase.near);
    expect(w.tracker.status.nearby.take(2).map((n) => n.plant.id), unorderedEquals(['basil', 'thyme']));
  });

  test('بعد قفل الكارت مبيفتحش تاني غير لما الزائر يبعد', () {
    final w = _Walk(plants)..stand(const Offset(11, 10), 4000);
    expect(w.opened, ['mint'], reason: 'واقف جنبها من الأول');
    w.tracker.closed('mint');
    w.stand(const Offset(11, 10), 5000);
    expect(w.opened, ['mint'], reason: 'لسه واقف جنبها');
    w
      ..walk(const Offset(10, 25))
      ..walk(const Offset(11, 10))
      ..stand(const Offset(11, 10), 8000);
    expect(w.opened, ['mint', 'mint']);
  });

  test('القراية الأدق ليها وزن أكبر في تقدير المكان', () {
    final t = Tracker(positions: plants)
      ..addFix(const Fix(Offset(0, 0), 2, 0))
      ..addFix(const Fix(Offset(20, 0), 20, 500));
    expect(t.position!.dx, lessThan(1));
  });

  test('لو الـ GPS بيقيس السرعة: المشي جنب النبتة مبيفتحش، والوقوف بيفتح بسرعة', () {
    final t = <String>[];
    final tr = Tracker(positions: plants, onOpen: t.add);
    var now = 0;
    // ماشي بسرعة ١٫٣ م/ث جنب النعناع، والمكان بيتهز شوية
    for (var x = 0.0; x <= 22; x += 1.3) {
      now += 1000;
      tr.addFix(Fix(Offset(x, 11 + (now % 3000 == 0 ? 1 : -1)), 5, now, speed: 1.3));
    }
    expect(t, isEmpty);
    // رجع وقف جنبها
    final arrive = now;
    while (t.isEmpty && now - arrive < 10000) {
      now += 1000;
      tr.addFix(Fix(Offset(11 + (now % 2000 == 0 ? 1.5 : -1.5), 10), 5, now, speed: .1));
    }
    expect(t, ['mint']);
    expect(now - arrive, lessThanOrEqualTo(3000));
  });
}
