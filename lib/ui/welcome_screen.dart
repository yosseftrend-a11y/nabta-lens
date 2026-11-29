import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/plants.dart';
import 'plant_art.dart';
import 'theme.dart';

/// أول شاشة: بتشرح الفكرة في ٣ خطوات.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key, required this.onStart, required this.onDemo});
  final VoidCallback onStart, onDemo;

  @override
  Widget build(BuildContext context) {
    final c = NColors.of(context), size = MediaQuery.sizeOf(context), wide = size.width >= 900;
    final scene = ExcludeSemantics(child: ClipRect(child: CustomPaint(painter: _ScenePainter(), size: Size.infinite)));
    final body = Padding(
      padding: EdgeInsets.fromLTRB(22, 8, 22, 24 + MediaQuery.paddingOf(context).bottom),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Text('امشي في المعرض،\nوالنبتة تعرّفك بنفسها', style: display(wide ? 44 : 32, color: NColors.onDeep, height: 1.18)),
        const SizedBox(height: 12),
        Text('أول ما تقف جنب أي نبتة، تفاصيلها هتفتح لك لوحدها: اسمها، وطريقة العناية بيها، وأهميتها.',
            style: TextStyle(fontSize: 17, height: 1.6, color: NColors.onDeep.withValues(alpha: .92))),
        const SizedBox(height: 16),
        for (final (i, (t, s)) in const [
          ('اسمح بالموقع', 'علشان التطبيق يعرف إنت فين في المعرض.'),
          ('اتمشى براحتك', 'الخريطة بتوريك أقرب نبتة ليك.'),
          ('اقف جنب النبتة', 'ثانيتين، وكارتها يفتح لوحده.'),
        ].indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: NColors.sun,
                child: Text(arNum(i + 1), style: display(16, color: const Color(0xFF1B2A12))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t, style: display(16, color: NColors.onDeep, weight: 600)),
                  Text(s, style: TextStyle(fontSize: 15, color: NColors.onDeep.withValues(alpha: .85))),
                ]),
              ),
            ]),
          ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: onStart,
          style: FilledButton.styleFrom(backgroundColor: NColors.sun, foregroundColor: const Color(0xFF1B2A12)),
          child: const Text('ابدأ الجولة'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: onDemo,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            foregroundColor: NColors.onDeep,
            side: BorderSide(color: Colors.white.withValues(alpha: .35), width: 1.5),
          ),
          child: const Text('جرّب العرض التجريبي'),
        ),
        const SizedBox(height: 12),
        Text('مكانك بيتحسب على موبايلك بس، ومش بيتبعت لأي حد.',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: NColors.onDeep.withValues(alpha: .7))),
      ]),
    );

    return Scaffold(
      backgroundColor: c.deep,
      body: wide
          ? Row(children: [
              Expanded(child: scene),
              Expanded(child: Center(child: SingleChildScrollView(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 560), child: body)))),
            ])
          : SingleChildScrollView(
              child: Column(children: [
                SizedBox(height: (size.height * .36).clamp(220.0, 360.0) + MediaQuery.paddingOf(context).top, child: scene),
                body,
              ]),
            ),
    );
  }
}

/// نباتات في أصص على أرض المعرض، والزائر (النقطة الصفرا) ماشي ووقف جنب واحدة.
class _ScenePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    // مساحة الرسم ٤٢٠×٢٦٠، كلها ظاهرة ومتمركزة على الأرض (تحت)
    final s = math.min(size.width / 420, size.height / 260);
    canvas
      ..save()
      ..translate((size.width - 420 * s) / 2, size.height - 260 * s)
      ..scale(s);
    canvas.drawCircle(const Offset(338, 74), 44, Paint()..color = NColors.sun.withValues(alpha: .95));
    canvas.drawPath(
        Path()
          ..moveTo(0, 170)
          ..quadraticBezierTo(80, 120, 170, 150)
          ..quadraticBezierTo(260, 180, 340, 135)
          ..quadraticBezierTo(380, 125, 420, 150)
          ..lineTo(420, 260)
          ..lineTo(0, 260)
          ..close(),
        Paint()..color = const Color(0xFF1A5230));
    canvas.drawPath(
        Path()
          ..moveTo(0, 205)
          ..quadraticBezierTo(120, 188, 240, 200)
          ..quadraticBezierTo(330, 208, 420, 196)
          ..lineTo(420, 260)
          ..lineTo(0, 260)
          ..close(),
        Paint()..color = const Color(0xFF0E3320));

    // أثر المشي
    final trail = Paint()
      ..color = NColors.sun.withValues(alpha: .75)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    for (var x = 10.0; x < 205; x += 9) {
      final y = 250 - (x - 10) * .09;
      canvas.drawCircle(Offset(x, y), 1.3, trail);
    }

    const ids = ['chamomile', 'fennel', 'hibiscus', 'geranium', 'aloe'];
    for (var i = 0; i < ids.length; i++) {
      canvas
        ..save()
        ..translate(18.0 + i * 78, 120.0 + (i.isOdd ? 6 : 0))
        ..scale(96 / 200);
      drawPlant(canvas, plantsById[ids[i]]!);
      canvas.restore();
    }

    const you = Offset(216, 232);
    canvas
      ..drawCircle(you, 16, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = NColors.sun.withValues(alpha: .5))
      ..drawCircle(you, 9, Paint()..color = NColors.sun.withValues(alpha: .25))
      ..drawCircle(you, 5.5, Paint()..color = NColors.sun)
      ..drawCircle(you, 5.5, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF123D23));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ScenePainter old) => false;
}
