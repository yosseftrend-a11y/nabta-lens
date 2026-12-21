import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/tour_controller.dart';
import '../core/tracker.dart';
import '../data/plants.dart';
import 'theme.dart';

/// خريطة المعرض: الأحواض، والنباتات، والزائر ودايرة دقة الموقع.
class MapView extends StatefulWidget {
  const MapView({super.key, required this.controller, required this.onPlantTap});
  final TourController controller;
  final void Function(String plantId, Offset globalPoint) onPlantTap;

  @override
  State<MapView> createState() => MapViewState();
}

class MapViewState extends State<MapView> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();
  final _visitor = _SmoothVisitor();
  _Fit? _fit;

  @override
  void initState() {
    super.initState();
    // مع كل فريم النقطة بتتزحلق ناحية المكان الجديد بدل ما تنط
    _pulse.addListener(() => _visitor.step(widget.controller.position, widget.controller.accuracy));
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  /// مكان دبوس النبتة على الشاشة (علشان الكارت يزهر منه).
  Offset? pinGlobal(String id) {
    final box = context.findRenderObject() as RenderBox?, p = widget.controller.world?.positions[id], f = _fit;
    if (box == null || p == null || f == null || !box.attached) return null;
    return box.localToGlobal(f.toScreen(p));
  }

  void _onTap(TapUpDetails d) {
    final c = widget.controller, f = _fit, w = c.world;
    if (f == null || w == null) return;
    for (final e in w.positions.entries) {
      if ((f.toScreen(e.value) - d.localPosition).distance <= 22) {
        widget.onPlantTap(e.key, d.globalPosition);
        return;
      }
    }
    c.walkTo(f.toWorld(d.localPosition));
  }

  @override
  Widget build(BuildContext context) {
    final colors = NColors.of(context);
    return LayoutBuilder(builder: (context, box) {
      final w = widget.controller.world;
      if (w != null) _fit = _Fit(w, box.biggest);
      return Semantics(
        label: 'خريطة المعرض',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: _onTap,
          child: CustomPaint(
            size: Size.infinite,
            painter: _MapPainter(widget.controller, _pulse, colors, Directionality.of(context), _visitor),
          ),
        ),
      );
    });
  }
}

class _Fit {
  _Fit(MapWorld w, Size size) {
    scale = math.min(size.width / w.width, size.height / w.height);
    origin = Offset((size.width - w.width * scale) / 2, (size.height - w.height * scale) / 2);
  }
  late final double scale;
  late final Offset origin;
  Offset toScreen(Offset m) => origin + m * scale;
  Offset toWorld(Offset s) => (s - origin) / scale;
}

/// مكان الزائر اللي بيترسم: بيتحرك بنعومة ناحية آخر مكان محسوب.
class _SmoothVisitor {
  Offset? pos;
  double acc = 3;
  final _clock = Stopwatch()..start();
  int _last = 0;

  void step(Offset? target, double? targetAcc) {
    final now = _clock.elapsedMilliseconds, dt = (now - _last).clamp(0, 100) / 1000;
    _last = now;
    if (target == null) {
      pos = null;
      return;
    }
    final p = pos;
    if (p == null || (target - p).distance > 25) {
      pos = target;
      acc = targetAcc ?? 3;
      return;
    }
    final k = 1 - math.exp(-dt / .18);
    pos = Offset.lerp(p, target, k);
    acc += ((targetAcc ?? acc) - acc) * k;
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.c, this.pulse, this.colors, this.dir, this.visitor) : super(repaint: Listenable.merge([c, pulse]));
  final TourController c;
  final _SmoothVisitor visitor;
  final Animation<double> pulse;
  final NColors colors;
  final TextDirection dir;

  void _text(Canvas canvas, String s, Offset at, double size, Color color, {FontWeight weight = FontWeight.w600, bool halo = true}) {
    TextPainter tp(Paint? fg) => TextPainter(
          text: TextSpan(
            text: s,
            style: TextStyle(
              fontFamily: kDisplay,
              fontSize: size,
              fontWeight: weight,
              fontVariations: [FontVariation('wght', weight == FontWeight.w700 ? 700 : 600)],
              color: fg == null ? color : null,
              foreground: fg,
            ),
          ),
          textDirection: dir,
        )..layout();
    final p = tp(null), o = at - Offset(p.width / 2, p.height / 2);
    if (halo) {
      tp(Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeJoin = StrokeJoin.round
            ..color = colors.map)
          .paint(canvas, o);
    }
    p.paint(canvas, o);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.map);
    final w = c.world;
    if (w == null) return;
    final f = _Fit(w, size);
    Rect rect(double x, double y, double ww, double hh) => Rect.fromPoints(f.toScreen(Offset(x, y)), f.toScreen(Offset(x + ww, y + hh)));

    if (w.demo) {
      final path = Paint()..color = colors.path;
      canvas
        ..drawRect(rect(0, 18.2, 60, 4.6), path)
        ..drawRect(rect(29, 0, 4.6, 41), path);
    }
    final titles = <Rect>[];
    for (final e in w.zoneRects.entries) {
      final r = rect(e.value.x, e.value.y, e.value.w, e.value.h);
      canvas.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(14)),
          Paint()..color = Color.lerp(e.key.tint, const Color(0xFF0C1610), colors.bedDim)!);
      final title = Offset(r.center.dx, r.top + 16);
      _text(canvas, e.key.name, title, 13, colors.muted);
      titles.add(Rect.fromCenter(center: title, width: 120, height: 22));
    }
    if (w.demo) _text(canvas, 'المدخل', f.toScreen(const Offset(31.3, 40)), 12, colors.muted);

    // في العرض التجريبي: المكان اللي الزائر ماشي له، ومكانه الحقيقي (من غير خطأ الـ GPS)
    if (c.mode == TourMode.demo) {
      final t = c.target;
      if (t != null) {
        final s = f.toScreen(t), p = Paint()
          ..color = colors.muted
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        canvas
          ..drawLine(s + const Offset(-6, -6), s + const Offset(6, 6), p)
          ..drawLine(s + const Offset(6, -6), s + const Offset(-6, 6), p);
      }
      canvas.drawCircle(
          f.toScreen(c.truth),
          4.5,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = colors.muted);
    }

    // الدبابيس
    final st = c.status, hot = <String>{
      if (st.phase != TourPhase.locating && st.nearest != null) st.nearest!.plant.id,
      if (c.flashId != null) c.flashId!,
    };
    final labels = <(String, Offset)>[];
    for (final e in w.positions.entries) {
      final s = f.toScreen(e.value), on = hot.contains(e.key);
      canvas
        ..drawCircle(s, on ? 13 : 11, Paint()..color = on ? colors.leaf : colors.bg)
        ..drawCircle(
            s,
            on ? 13 : 11,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = on ? 4 : 2.5
              ..color = on ? NColors.sun : colors.leaf);
      canvas
        ..save()
        ..translate(s.dx, s.dy)
        ..rotate(.7);
      canvas.drawPath(
          Path()
            ..moveTo(0, -6.5)
            ..cubicTo(5.4, -2.8, 5.4, 3.4, 0, 6.5)
            ..cubicTo(-5.4, 3.4, -5.4, -2.8, 0, -6.5),
          Paint()..color = on ? colors.bg : colors.leaf);
      canvas.restore();
      if (on) labels.add((plantsById[e.key]!.shortName, s));
    }
    // الزائر
    final pos = visitor.pos ?? c.position;
    if (pos != null) {
      final s = f.toScreen(pos), acc = (visitor.pos == null ? c.accuracy ?? 3 : visitor.acc) * f.scale, t = pulse.value;
      canvas
        ..drawCircle(s, math.max(10, acc), Paint()..color = NColors.sun.withValues(alpha: .2))
        ..drawCircle(
            s,
            math.max(10, acc),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = NColors.sun)
        ..drawCircle(
            s,
            8 + t * 18,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = NColors.sun.withValues(alpha: 1 - t))
        ..drawCircle(s, 8, Paint()..color = NColors.sun)
        ..drawCircle(
            s,
            8,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3
              ..color = const Color(0xFF1B2A12));
    }

    // اسم النبتة في كبسولة فوق الدبوس، ولو هيركب على اسم الحوض ينزل تحته
    for (final (name, s) in labels) {
      final tp = TextPainter(
        text: TextSpan(
          text: name,
          style: TextStyle(fontFamily: kDisplay, fontSize: 14, fontVariations: const [FontVariation('wght', 700)], color: colors.ink),
        ),
        textDirection: dir,
      )..layout();
      Rect box(Offset c) => Rect.fromCenter(center: c, width: tp.width + 16, height: tp.height + 6);
      var r = box(s - Offset(0, 22 + tp.height / 2));
      if (titles.any((t) => t.overlaps(r))) r = box(s + Offset(0, 22 + tp.height / 2));
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(99)), Paint()..color = colors.bg.withValues(alpha: .95));
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(99)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = colors.leaf);
      tp.paint(canvas, r.center - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) => old.colors != colors || old.c != c;
}
