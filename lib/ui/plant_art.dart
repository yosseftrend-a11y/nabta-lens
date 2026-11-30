import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/plants.dart';

/// رسمة النبتة في أصيص. مؤقتة لحد ما توصل صور النباتات من المعهد.
class PlantArtView extends StatelessWidget {
  const PlantArtView(this.plant, {super.key, this.bloom = 1});
  final Plant plant;

  /// ٠ = الزهور مقفولة، ١ = مفتوحة. بيُستخدم في حركة التزهير.
  final double bloom;

  @override
  Widget build(BuildContext context) =>
      ExcludeSemantics(child: CustomPaint(painter: PlantArtPainter(plant, bloom: bloom), size: Size.infinite));
}

class _Seeded {
  _Seeded(String id) {
    for (final c in id.codeUnits) {
      _s = (_s * 31 + c) % 2147483647;
    }
  }
  int _s = 7;
  double next() => (_s = _s * 16807 % 2147483647) / 2147483647;
}

Color shade(Color c, double f) => Color.lerp(c, f < 0 ? Colors.black : Colors.white, f.abs())!;

class PlantArtPainter extends CustomPainter {
  PlantArtPainter(this.plant, {this.bloom = 1});
  final Plant plant;
  final double bloom;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height) / 200;
    canvas
      ..save()
      ..translate((size.width - 200 * s) / 2, (size.height - 200 * s) / 2)
      ..scale(s);
    drawPlant(canvas, plant, bloom);
    canvas.restore();
  }

  @override
  bool shouldRepaint(PlantArtPainter old) => old.plant != plant || old.bloom != bloom;
}

/// بترسم النبتة في مساحة ٢٠٠×٢٠٠.
void drawPlant(Canvas canvas, Plant plant, [double bloom = 1]) {
  final a = plant.art, r = _Seeded(plant.id), leaf = a.leaf;
  final stems = a.stems, sz = a.size;
  final fill = Paint()..isAntiAlias = true;
  Paint stroke(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  canvas.drawOval(Rect.fromCenter(center: const Offset(100, 196), width: 88, height: 8),
      Paint()..color = Colors.black.withValues(alpha: .18));

  double fan(int i) =>
      (stems == 1 ? 0 : -1 + 2 * i / (stems - 1)) * (a.type == ArtType.succulent ? 72 : 48) + (r.next() - .5) * 12;
  Offset tip(double ang, double len) {
    final t = ang * math.pi / 180;
    return Offset(100 + math.sin(t) * len, 150 - math.cos(t) * len);
  }

  Offset along(Offset p, double t) => Offset(100 + (p.dx - 100) * t, 150 + (p.dy - 150) * t);
  void stem(Offset p, [double w = 2.2]) {
    final path = Path()
      ..moveTo(100, 150)
      ..quadraticBezierTo((100 + p.dx) / 2 + (r.next() - .5) * 10, (150 + p.dy) / 2, p.dx, p.dy);
    canvas.drawPath(path, stroke(shade(leaf, -.25), w));
  }

  // الزهور بتكبر من مركزها مع حركة التزهير
  void petals(Offset c, void Function() draw) {
    if (bloom <= 0) return;
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..scale(bloom)
      ..translate(-c.dx, -c.dy);
    draw();
    canvas.restore();
  }

  void ellipse(Offset c, double rx, double ry, Color color) =>
      canvas.drawOval(Rect.fromCenter(center: c, width: rx * 2, height: ry * 2), fill..color = color);

  for (var i = 0; i < stems; i++) {
    final ang = fan(i);
    switch (a.type) {
      case ArtType.leafy:
        final p = tip(ang, (62 + r.next() * 30) * sz);
        stem(p);
        const ts = [.35, .55, .75, .95];
        for (var k = 0; k < ts.length; k++) {
          final l = along(p, ts[k]), rot = ang + (k.isOdd ? 48 : -48), c = shade(leaf, (r.next() - .5) * .25);
          canvas
            ..save()
            ..translate(l.dx, l.dy)
            ..rotate(rot * math.pi / 180);
          ellipse(Offset(0, -9 * sz), 6.5 * sz, 10.5 * sz, c);
          canvas
            ..drawLine(Offset.zero, Offset(0, -17 * sz), stroke(shade(c, -.3), .9))
            ..restore();
        }
        if (a.flower != null && i.isEven) {
          final pts = [for (var k = 0; k < 5; k++) Offset(p.dx + (r.next() - .5) * 4, p.dy - 4 - k * 4)];
          petals(p, () {
            for (final q in pts) {
              canvas.drawCircle(q, 2.4, fill..color = a.flower!);
            }
          });
        }
      case ArtType.needle:
        final p = tip(ang * .8, a.short ? 34 + r.next() * 22 : 60 + r.next() * 34);
        stem(p, 2.6);
        final len = a.short ? 4.0 : 7.0;
        for (var t = .2; t <= 1; t += .07) {
          final l = along(p, t), paint = stroke(shade(leaf, (r.next() - .5) * .3), 2.3);
          canvas
            ..drawLine(l, l + Offset(-len, -len * .6), paint)
            ..drawLine(l, l + Offset(len, -len * .6), paint);
          if (t > .55 && r.next() < .35) {
            final f = Offset(l.dx + (r.next() - .5) * 8, l.dy - 2);
            petals(f, () => canvas.drawCircle(f, 2.3, fill..color = a.flower!));
          }
        }
      case ArtType.daisy:
        final p = tip(ang * .9, 50 + r.next() * 50);
        stem(p, 1.6);
        final l = along(p, .4);
        canvas.drawPath(
            Path()
              ..moveTo(l.dx, l.dy)
              ..relativeQuadraticBezierTo(-9, -4, -13, -12)
              ..moveTo(l.dx, l.dy)
              ..relativeQuadraticBezierTo(9, -5, 12, -13),
            stroke(leaf, 1.6));
        petals(p, () {
          for (var k = 0; k < 12; k++) {
            canvas
              ..save()
              ..translate(p.dx, p.dy)
              ..rotate(k * 30 * math.pi / 180);
            ellipse(const Offset(0, -6.5), 2.1, 4.6, a.flower!);
            canvas.restore();
          }
          canvas.drawCircle(p, 4, fill..color = a.eye!);
        });
      case ArtType.umbel:
        final p = tip(ang * .75, (a.tall ? 88 : 62) + r.next() * 26);
        stem(p, 2);
        for (var t = .25; t < .85; t += .2) {
          final l = along(p, t);
          canvas.drawPath(
              Path()
                ..moveTo(l.dx, l.dy)
                ..relativeQuadraticBezierTo(-10, -6, -16, -18)
                ..moveTo(l.dx, l.dy)
                ..relativeQuadraticBezierTo(10, -6, 16, -18)
                ..moveTo(l.dx, l.dy)
                ..relativeQuadraticBezierTo(-4, -8, -4, -20),
              stroke(shade(leaf, (r.next() - .5) * .2), 1.3));
        }
        for (var k = 0; k < 7; k++) {
          final ra = (-60 + k * 20) * math.pi / 180;
          final e = Offset(p.dx + math.sin(ra) * 13, p.dy - math.cos(ra) * 9 - 3);
          canvas.drawLine(p, e, stroke(leaf, 1)..strokeCap = StrokeCap.butt);
          petals(e, () {
            canvas
              ..drawCircle(e, 2.6, fill..color = a.flower!)
              ..drawCircle(e + const Offset(-2, 1.5), 1.8, fill)
              ..drawCircle(e + const Offset(2, 1.5), 1.8, fill);
          });
        }
      case ArtType.succulent:
        final len = 46 + r.next() * 40, p = tip(ang, len), t = ang * math.pi / 180;
        final n = Offset(math.cos(t) * 8, math.sin(t) * 8), m = Offset((100 + p.dx) / 2, (150 + p.dy) / 2);
        final shape = Path()
          ..moveTo(100 - n.dx, 150 - n.dy)
          ..quadraticBezierTo(m.dx - n.dx, m.dy - n.dy, p.dx, p.dy)
          ..quadraticBezierTo(m.dx + n.dx, m.dy + n.dy, 100 + n.dx, 150 + n.dy)
          ..close();
        canvas.drawPath(
            shape,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [shade(leaf, -.2), shade(leaf, .25)],
              ).createShader(shape.getBounds()));
        for (var k = 0; k < 4; k++) {
          canvas.drawCircle(along(p, .3 + k * .15), 1.2, fill..color = Colors.white.withValues(alpha: .55));
        }
      case ArtType.lobed:
        final p = tip(ang, 40 + r.next() * 42);
        stem(p, 2);
        for (final t in const [.45, .8]) {
          final l = along(p, t), c = shade(leaf, (r.next() - .5) * .25), sgn = r.next() < .5 ? -1 : 1;
          final o = Offset(l.dx + sgn * 9, l.dy - 3);
          fill.color = c;
          canvas
            ..drawCircle(o, 7, fill)
            ..drawCircle(o + const Offset(-6, -3), 5.2, fill)
            ..drawCircle(o + const Offset(6, -3), 5.2, fill)
            ..drawCircle(o + const Offset(0, -7), 5.2, fill);
        }
        if (i.isEven) {
          final c = p + const Offset(0, -3);
          petals(c, () {
            for (var k = 0; k < 5; k++) {
              final d = k * 72 * math.pi / 180;
              canvas.drawCircle(c + Offset(math.sin(d) * 5, -math.cos(d) * 5), 3.6, fill..color = a.flower!);
            }
            canvas.drawCircle(c, 2, fill..color = shade(a.flower!, -.35));
          });
        }
      case ArtType.flower:
        final p = tip(ang * 1.1, 74 + r.next() * 26);
        stem(p, 3);
        for (var k = 0; k < 2; k++) {
          final l = along(p, k == 0 ? .35 : .62), rot = ang + (k == 1 ? 55 : -55), c = shade(leaf, (r.next() - .5) * .2);
          canvas
            ..save()
            ..translate(l.dx, l.dy)
            ..rotate(rot * math.pi / 180);
          ellipse(const Offset(0, -12), 6, 12, c);
          for (final s in const [-35, 35]) {
            canvas
              ..save()
              ..rotate(s * math.pi / 180);
            ellipse(const Offset(0, -9), 5, 10, c);
            canvas.restore();
          }
          canvas.restore();
        }
        if (i == 1) {
          petals(p, () {
            for (var k = 0; k < 5; k++) {
              canvas
                ..save()
                ..translate(p.dx, p.dy)
                ..rotate(k * 72 * math.pi / 180);
              ellipse(const Offset(0, -9), 7, 9.5, shade(a.flower!, .45));
              canvas.restore();
            }
            canvas.drawCircle(p, 5, fill..color = a.flower!);
          });
        } else {
          petals(p, () {
            canvas.drawPath(
                Path()
                  ..moveTo(p.dx, p.dy + 2)
                  ..relativeCubicTo(-6, -4, -6, -14, 0, -20)
                  ..relativeCubicTo(6, 6, 6, 16, 0, 20)
                  ..close(),
                fill..color = a.flower!);
          });
        }
    }
  }

  // الأصيص
  final pot = Path()
    ..moveTo(70, 158)
    ..lineTo(130, 158)
    ..lineTo(123, 195)
    ..lineTo(77, 195)
    ..close();
  canvas
    ..drawPath(
        pot,
        Paint()
          ..shader = const LinearGradient(colors: [Color(0xFFD77A4D), Color(0xFFA64E27)])
              .createShader(const Rect.fromLTWH(70, 158, 60, 37)))
    ..drawRRect(RRect.fromLTRBR(63, 148, 137, 160, const Radius.circular(3)), Paint()..color = const Color(0xFFC96A3D))
    ..drawRRect(RRect.fromLTRBR(63, 148, 137, 152, const Radius.circular(2)), Paint()..color = const Color(0xFFE08A5C));
}
