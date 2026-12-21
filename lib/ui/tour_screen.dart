import 'dart:async';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../core/tour_controller.dart';
import '../core/tracker.dart';
import 'map_view.dart';
import 'plant_art.dart';
import 'theme.dart';

/// شاشة الجولة: الخريطة فوق، ولوحة الحالة تحتها (أو جنبها على الشاشات الكبيرة).
class TourScreen extends StatefulWidget {
  const TourScreen({super.key, required this.controller, required this.openPlant, this.onHome});
  final TourController controller;

  /// يرجّع لشاشة الترحيب.
  final VoidCallback? onHome;

  /// بيفتح كارت النبتة كدايرة بتكبر من النقطة دي.
  final Future<void> Function(String plantId, Offset from, {bool auto}) openPlant;

  @override
  State<TourScreen> createState() => TourScreenState();
}

class TourScreenState extends State<TourScreen> {
  final _mapKey = GlobalKey<MapViewState>();
  StreamSubscription<String>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.controller.openRequests.listen((id) {
      if (!mounted) return;
      final from = _mapKey.currentState?.pinGlobal(id) ?? MediaQuery.sizeOf(context).center(Offset.zero);
      widget.openPlant(id, from, auto: true);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Offset? pinGlobal(String id) => _mapKey.currentState?.pinGlobal(id);

  @override
  Widget build(BuildContext context) {
    final c = widget.controller, colors = NColors.of(context);
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final map = ColoredBox(
          color: colors.map,
          child: MapView(key: _mapKey, controller: c, onPlantTap: (id, at) => widget.openPlant(id, at)),
        );
        final sheet = _StatusSheet(controller: c, openPlant: widget.openPlant);
        return Column(children: [
          _TopBar(controller: c, onHome: widget.onHome),
          if (c.mode == TourMode.demo) _DemoBar(controller: c),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => box.maxWidth >= 900
                  ? Row(children: [
                      Expanded(child: map),
                      Container(
                        width: 360,
                        decoration: BoxDecoration(border: BorderDirectional(end: BorderSide(color: colors.line))),
                        child: Center(child: SingleChildScrollView(child: sheet)),
                      ),
                    ])
                  : Column(children: [
                      Expanded(child: map),
                      DecoratedBox(
                        decoration: BoxDecoration(color: colors.bg, border: Border(top: BorderSide(color: colors.line))),
                        child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 176), child: sheet),
                      ),
                    ]),
            ),
          ),
        ]);
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.controller, this.onHome});
  final TourController controller;
  final VoidCallback? onHome;

  @override
  Widget build(BuildContext context) {
    final c = NColors.of(context), acc = controller.accuracy;
    final dot = acc == null ? NColors.onDeep.withValues(alpha: .6) : acc <= 5 ? NColors.good : acc <= 10 ? NColors.sun : NColors.weak;
    return Container(
      color: c.deep,
      padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 10, 16, 12),
      child: Row(children: [
        Expanded(
          child: Semantics(
            button: onHome != null,
            label: 'الرئيسية',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onHome,
              child: Row(children: [
                const LeafLogo(),
                const SizedBox(width: 10),
                Expanded(
                    child: Text('معرض النباتات الطبية والعطرية',
                        style: display(16, color: NColors.onDeep, weight: 600, height: 1.3))),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(99)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(acc == null ? 'بنحدد مكانك…' : 'دقة الموقع ± ${arNum(acc)} م',
                style: const TextStyle(fontSize: 13, color: NColors.onDeep)),
          ]),
        ),
      ]),
    );
  }
}

class LeafLogo extends StatelessWidget {
  const LeafLogo({super.key, this.size = 26});
  final double size;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: -math.pi / 4,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF8FD19E), Color(0xFF2F8A4A)]),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(size / 2),
              bottomLeft: Radius.circular(size / 2),
              bottomRight: Radius.circular(size / 2),
            ),
          ),
        ),
      );
}

class _DemoBar extends StatelessWidget {
  const _DemoBar({required this.controller});
  final TourController controller;

  @override
  Widget build(BuildContext context) {
    final c = NColors.of(context);
    return Container(
      width: double.infinity,
      color: Color.lerp(c.bg, NColors.sun, .22),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 6,
        children: [
          Text(controller.demoMessage ?? '', style: const TextStyle(fontSize: 14)),
          SegmentedButton<double>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              selectedBackgroundColor: c.ink,
              selectedForegroundColor: c.bg,
              textStyle: const TextStyle(fontFamily: kText, fontSize: 13),
            ),
            segments: const [
              ButtonSegment(value: 1, label: Text('GPS دقيق')),
              ButtonSegment(value: 3, label: Text('عادي')),
              ButtonSegment(value: 7, label: Text('ضعيف')),
            ],
            selected: {controller.noise},
            onSelectionChanged: (v) => controller.setNoise(v.first),
          ),
        ],
      ),
    );
  }
}

/// لوحة الحالة: بنحدد مكانك / ماشي / قريب من كذا نبتة / واقف جنب نبتة.
class _StatusSheet extends StatelessWidget {
  const _StatusSheet({required this.controller, required this.openPlant});
  final TourController controller;
  final Future<void> Function(String plantId, Offset from, {bool auto}) openPlant;

  @override
  Widget build(BuildContext context) {
    final c = NColors.of(context), ctl = controller, st = ctl.status;
    final kicker = TextStyle(fontSize: 14, color: c.muted);
    final big = display(22, weight: 600, height: 1.3);
    Widget body;
    String key;

    if (ctl.mode == TourMode.gps && ctl.problem != TourProblem.none) {
      key = 'problem${ctl.problem}';
      final (title, text, action, onAction) = switch (ctl.problem) {
        TourProblem.serviceOff => ('الموقع مقفول', 'شغّل خدمة الموقع (GPS) في الموبايل علشان نعرف إنت جنب أنهي نبتة.', 'افتح الإعدادات', () => Geolocator.openLocationSettings()),
        TourProblem.deniedForever => ('محتاجين إذن الموقع', 'فعّل إذن الموقع للتطبيق من الإعدادات، أو تصفّح كل النباتات.', 'افتح الإعدادات', () => Geolocator.openAppSettings()),
        _ => ('محتاجين إذن الموقع', 'من غير الموقع مش هنعرف إنت جنب أنهي نبتة.', 'اسمح بالموقع', () => ctl.startGps()),
      };
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: big),
        const SizedBox(height: 6),
        Text(text),
        const SizedBox(height: 12),
        FilledButton(onPressed: onAction, child: Text(action)),
        TextButton(onPressed: () => ctl.startDemo(), child: const Text('جرّب العرض التجريبي')),
      ]);
    } else if (st.phase == TourPhase.locating) {
      key = 'locating';
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('ثانية واحدة', style: kicker),
        Text('بنحدد مكانك في المعرض…', style: big),
        const SizedBox(height: 6),
        Text('لو الموبايل سألك عن الموقع، اختار "السماح".', style: TextStyle(fontSize: 13, color: c.muted)),
      ]);
    } else if (st.phase == TourPhase.locking) {
      final n = st.nearest!;
      key = 'lock${n.plant.id}';
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          SizedBox(
            width: 56,
            height: 56,
            child: TweenAnimationBuilder<double>(
              key: ValueKey(n.plant.id),
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: math.max(600, st.holdLeftMs)),
              builder: (_, v, _) => CircularProgressIndicator(value: v, strokeWidth: 5, color: c.leaf, backgroundColor: c.line),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('إنت جنب', style: kicker),
              Text(n.plant.name, style: big),
            ]),
          ),
        ]),
        const SizedBox(height: 8),
        Text('اقف مكانك ثانيتين وكارتها هيفتح لوحده.', style: TextStyle(fontSize: 13, color: c.muted)),
      ]);
    } else if (st.phase == TourPhase.near) {
      final near = st.nearby.where((n) => n.distance <= 19).take(3).toList();
      key = 'near${near.map((n) => n.plant.id).join()}';
      final wide = MediaQuery.sizeOf(context).width >= 900;
      final cards = [for (var i = 0; i < near.length; i++) _Candidate(n: near[i], first: i == 0, row: wide, openPlant: openPlant)];
      body = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('إنت قريب من النباتات دي. دوس على اللي قدامك:', style: kicker),
        const SizedBox(height: 10),
        if (wide)
          ...[for (final w in cards) Padding(padding: const EdgeInsets.only(bottom: 8), child: w)]
        else
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: i < cards.length ? cards[i] : const SizedBox()),
            ],
          ]),
      ]);
    } else {
      final n = st.nearest;
      key = 'walk';
      body = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('اتمشى في المعرض، وأول ما تقرّب من نبتة هتعرّفك بنفسها.', style: kicker),
        if (n != null) ...[
          const SizedBox(height: 12),
          Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: c.paper, shape: BoxShape.circle),
              child: Transform.rotate(
                // السهم بيشاور ناحية النبتة على الخريطة
                angle: math.atan2(n.pos.dy - ctl.position!.dy, n.pos.dx - ctl.position!.dx) + math.pi / 2,
                child: Icon(Icons.navigation_rounded, color: c.leaf),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('أقرب نبتة', style: kicker),
                Text('${n.plant.name} · ${meters(n.distance)}', style: big),
              ]),
            ),
          ]),
        ],
      ]);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: KeyedSubtree(key: ValueKey(key), child: body),
      ),
    );
  }
}

class _Candidate extends StatelessWidget {
  const _Candidate({required this.n, required this.first, required this.row, required this.openPlant});
  final Nearby n;
  final bool first, row;
  final Future<void> Function(String plantId, Offset from, {bool auto}) openPlant;

  @override
  Widget build(BuildContext context) {
    final c = NColors.of(context);
    final art = SizedBox(width: 54, height: 54, child: PlantArtView(n.plant));
    final name = Text(n.plant.shortName,
        textAlign: row ? TextAlign.start : TextAlign.center, style: display(14, weight: 600, height: 1.25));
    final dist = Text(meters(n.distance), style: TextStyle(fontSize: 13, color: c.muted));
    return Material(
      color: first ? Color.lerp(c.bg, c.leaf, .1) : c.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: first ? c.leaf : c.line, width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTapUp: (d) => openPlant(n.plant.id, d.globalPosition),
        onTap: () {},
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
          child: row
              ? Row(children: [
                  art,
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [name, dist])),
                ])
              : Column(children: [art, name, dist]),
        ),
      ),
    );
  }
}
