import 'package:material_ui/material_ui.dart';

import '../data/plants.dart';
import 'plant_art.dart';
import 'theme.dart';
import 'tour_screen.dart' show LeafLogo;

/// كل النباتات: بحث وفلتر بالمناطق. ده كمان الحل الاحتياطي لو الموقع مش شغال.
class PlantsScreen extends StatefulWidget {
  const PlantsScreen({super.key, required this.openPlant, required this.openTeam});
  final Future<void> Function(String plantId, Offset from, {bool auto}) openPlant;
  final VoidCallback openTeam;

  @override
  State<PlantsScreen> createState() => _PlantsScreenState();
}

/// البحث مش بيفرق بين أ وإ وا، ولا بين ة وه، ولا بين ى وي، ولا التشكيل.
String normalizeArabic(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[ً-ْـ]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي');

class _PlantsScreenState extends State<PlantsScreen> {
  String _q = '';
  String _zone = 'all';

  @override
  Widget build(BuildContext context) {
    final c = NColors.of(context), q = normalizeArabic(_q.trim());
    final items = plants
        .where((p) => (_zone == 'all' || p.zone == _zone) && (q.isEmpty || normalizeArabic('${p.name} ${p.latin}').contains(q)))
        .toList();

    return Column(children: [
      Container(
        color: c.deep,
        padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 12, 16, 12),
        child: Row(children: [
          const LeafLogo(),
          const SizedBox(width: 10),
          Text('كل النباتات', style: display(17, color: NColors.onDeep, weight: 600)),
        ]),
      ),
      Expanded(
        child: CustomScrollView(slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            sliver: SliverToBoxAdapter(
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                style: const TextStyle(fontSize: 16),
                decoration: InputDecoration(
                  hintText: 'ابحث بالاسم العربي أو العلمي',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: c.paper,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c.line)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: c.line, width: 1.5)),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 60,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                children: [
                  for (final (id, name) in [('all', 'الكل'), for (final z in zones) (z.id, z.name)])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(name),
                        selected: _zone == id,
                        showCheckmark: false,
                        selectedColor: c.leaf,
                        labelStyle: TextStyle(color: _zone == id ? c.bg : c.ink, fontFamily: kText),
                        onSelected: (_) => setState(() => _zone = id),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (items.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text('مفيش نبتة بالاسم ده. جرّب كلمة تانية.', textAlign: TextAlign.center, style: TextStyle(color: c.muted)),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 200,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: .8,
              ),
              itemCount: items.length,
              itemBuilder: (context, i) => _PlantCard(items[i], onTap: widget.openPlant),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
              child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('البيانات دي تجريبية لحد ما توصل داتا المعهد.', style: TextStyle(fontSize: 13, color: c.muted)),
                TextButton(onPressed: widget.openTeam, child: const Text('وضع الفريق')),
              ]),
            ),
          ),
        ]),
      ),
    ]);
  }
}

class _PlantCard extends StatelessWidget {
  const _PlantCard(this.plant, {required this.onTap});
  final Plant plant;
  final Future<void> Function(String plantId, Offset from, {bool auto}) onTap;

  @override
  Widget build(BuildContext context) {
    final c = NColors.of(context);
    return Material(
      color: c.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: c.line, width: 1.5)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTapUp: (d) => onTap(plant.id, d.globalPosition),
        onTap: () {},
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: PlantArtView(plant)),
            Text(plant.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: display(16, weight: 600, height: 1.3)),
            Text(plant.latin,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: c.muted, fontStyle: FontStyle.italic)),
          ]),
        ),
      ),
    );
  }
}
