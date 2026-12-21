import 'dart:math' as math;
import 'dart:async';

import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart';

import '../core/voice.dart';
import '../data/plants.dart';
import 'plant_art.dart';
import 'theme.dart';

/// الكارت بيفتح كدايرة بتكبر من مكان النبتة (على الخريطة أو في القايمة).
class BloomRoute<T> extends PageRouteBuilder<T> {
  BloomRoute({required Offset center, required WidgetBuilder builder})
      : super(
          opaque: false,
          transitionDuration: const Duration(milliseconds: 650),
          reverseTransitionDuration: const Duration(milliseconds: 380),
          pageBuilder: (context, _, _) => builder(context),
          transitionsBuilder: (context, animation, _, child) {
            final t = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
            return AnimatedBuilder(
              animation: t,
              child: child,
              builder: (context, child) => ClipPath(clipper: _CircleClip(center, t.value), child: child),
            );
          },
        );
}

class _CircleClip extends CustomClipper<Path> {
  _CircleClip(this.center, this.t);
  final Offset center;
  final double t;

  @override
  Path getClip(Size size) {
    final far = [Offset.zero, Offset(size.width, 0), Offset(0, size.height), Offset(size.width, size.height)]
        .map((c) => (c - center).distance)
        .reduce(math.max);
    return Path()..addOval(Rect.fromCircle(center: center, radius: far * t));
  }

  @override
  bool shouldReclip(_CircleClip old) => old.t != t || old.center != center;
}

/// نتيجة قفل الكارت: لو الزائر عايز يشوف مكانها على الخريطة.
enum PlantResult { closed, showOnMap }

class PlantScreen extends StatefulWidget {
  const PlantScreen({super.key, required this.plant});
  final Plant plant;

  @override
  State<PlantScreen> createState() => _PlantScreenState();
}

class _PlantScreenState extends State<PlantScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _bloom = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  final _tts = FlutterTts();
  final _voice = Voice();
  final _subs = <StreamSubscription<void>>[];
  bool _speaking = false;
  bool _usingTts = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 380), () {
      if (mounted) _bloom.forward();
    });
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
    _subs
      ..add(_voice.onComplete.listen((_) {
        if (mounted && !_usingTts) setState(() => _speaking = false);
      }))
      ..add(_voice.onFailed.listen((_) {
        // التسجيل مش موجود للنبتة دي: نقراها بصوت الموبايل
        if (mounted && _speaking && !_usingTts) _speakTts();
      }));
  }

  @override
  void dispose() {
    _tts.stop();
    for (final s in _subs) {
      s.cancel();
    }
    _voice.dispose();
    _bloom.dispose();
    super.dispose();
  }

  Future<void> _speak() async {
    if (_speaking) {
      _voice.stop();
      if (_usingTts) _tts.stop();
      setState(() => _speaking = false);
      return;
    }
    setState(() => _speaking = true);
    // التسجيل الصوتي بالعامية المصرية. لازم يبدأ فورًا مع اللمسة من غير أي انتظار قبله،
    // ولو مش موجود للنبتة دي نرجع لصوت الموبايل.
    _usingTts = false;
    if (await _voice.play(widget.plant.id)) return;
    await _speakTts();
  }

  Future<void> _speakTts() async {
    final p = widget.plant;
    try {
      _usingTts = true;
      await _tts.setLanguage('ar-EG');
      await _tts.setSpeechRate(.45);
      await _tts.speak('${p.name}. ${p.about} ${p.uses.join('. ')}');
    } catch (_) {
      if (mounted) setState(() => _speaking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.plant, c = NColors.of(context), wide = MediaQuery.sizeOf(context).width >= 700;
    final top = MediaQuery.paddingOf(context).top;

    final art = SizedBox(
      height: wide ? 280 : 220,
      child: AnimatedBuilder(
        animation: _bloom,
        builder: (_, _) => PlantArtView(p, bloom: Curves.easeOutBack.transform(_bloom.value)),
      ),
    );
    final titles = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .14), borderRadius: BorderRadius.circular(99)),
          child: Text(zoneName(p.zone), style: const TextStyle(fontSize: 13, color: NColors.onDeep)),
        ),
        const SizedBox(height: 10),
        Text(p.name, style: display(wide ? 44 : 34, color: NColors.onDeep, height: 1.15)),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(children: [
            TextSpan(
                text: p.latin,
                style: const TextStyle(fontStyle: FontStyle.italic, fontFamily: 'serif', fontFamilyFallback: ['Georgia'])),
            TextSpan(text: ' · ${p.family}'),
          ]),
          style: TextStyle(fontSize: 15, color: NColors.onDeep.withValues(alpha: .85)),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: c.bg,
      body: CustomScrollView(slivers: [
        SliverToBoxAdapter(
          child: Container(
            color: c.deep,
            padding: EdgeInsets.fromLTRB(20, top + 8, 20, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: IconButton(
                  tooltip: 'رجوع',
                  style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: .14), minimumSize: const Size(44, 44)),
                  onPressed: () => Navigator.pop(context, PlantResult.closed),
                  icon: const Icon(Icons.arrow_back, color: NColors.onDeep),
                ),
              ),
              if (wide)
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Expanded(child: art), const SizedBox(width: 24), Expanded(child: titles)])
              else ...[art, const SizedBox(height: 8), titles],
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 18, 20, 36 + MediaQuery.paddingOf(context).bottom),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    OutlinedButton.icon(
                      onPressed: _speak,
                      style: OutlinedButton.styleFrom(foregroundColor: c.leaf, side: BorderSide(color: c.leaf, width: 1.5)),
                      icon: Icon(_speaking ? Icons.stop_rounded : Icons.volume_up_rounded),
                      label: Text(_speaking ? 'إيقاف' : 'اسمع'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context, PlantResult.showOnMap),
                      icon: const Icon(Icons.place_outlined),
                      label: const Text('مكانها على الخريطة'),
                    ),
                  ]),
                  const SizedBox(height: 24),
                  _Section('عن النبتة', Text(p.about, style: const TextStyle(fontSize: 17, height: 1.65))),
                  _Section('طريقة العناية', _CareGrid(p.care)),
                  _Section(
                    'أهميتها واستخداماتها',
                    Column(
                      children: [
                        for (final u in p.uses)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Padding(
                                padding: const EdgeInsetsDirectional.only(top: 9, end: 12),
                                child: Transform.rotate(
                                  angle: -.8,
                                  child: Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: c.leaf,
                                      borderRadius: const BorderRadius.only(
                                          topLeft: Radius.circular(5), bottomLeft: Radius.circular(5), bottomRight: Radius.circular(5)),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(child: Text(u, style: const TextStyle(fontSize: 16, height: 1.55))),
                            ]),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Color.lerp(c.bg, NColors.sun, .2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('تعرف إن…', style: display(18, weight: 600)),
                      const SizedBox(height: 6),
                      Text(p.fact, style: const TextStyle(fontSize: 16, height: 1.6)),
                    ]),
                  ),
                  const SizedBox(height: 18),
                  Text('بيانات تجريبية لحد ما توصل داتا المعهد.', style: TextStyle(fontSize: 13, color: c.muted)),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.child);
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(title, style: display(19, weight: 600)),
          const SizedBox(height: 10),
          child,
        ]),
      );
}

class _CareGrid extends StatelessWidget {
  const _CareGrid(this.care);
  final Care care;

  @override
  Widget build(BuildContext context) {
    final c = NColors.of(context);
    final items = [
      (Icons.water_drop_rounded, const Color(0xFF4A90C2), 'الري', care.water),
      (Icons.wb_sunny_rounded, NColors.sun, 'الشمس', care.sun),
      (Icons.grass_rounded, const Color(0xFF8A5A3B), 'التربة', care.soil),
      (Icons.calendar_month_rounded, c.leaf, 'الموسم', care.season),
    ];
    return LayoutBuilder(builder: (context, box) {
      final two = box.maxWidth >= 460;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final (icon, color, label, value) in items)
            Container(
              width: two ? (box.maxWidth - 10) / 2 : box.maxWidth,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: c.paper, borderRadius: BorderRadius.circular(14)),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(icon, color: color, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(label, style: TextStyle(fontSize: 14, color: c.muted)),
                    Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.45)),
                  ]),
                ),
              ]),
            ),
        ],
      );
    });
  }
}
