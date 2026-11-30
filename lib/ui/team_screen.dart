import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';

import '../core/store.dart';
import '../data/plants.dart';
import 'theme.dart';

/// وضع الفريق: اختبار دقة الـ GPS في المعرض، وتسجيل مكان كل نبتة قبل الافتتاح.
class TeamScreen extends StatefulWidget {
  const TeamScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  StreamSubscription<Position>? _test;
  final _accs = <double>[];
  String? _error;

  String _plantId = plants.first.id;
  bool _recording = false;
  int _left = 0;
  String _status = '';

  @override
  void dispose() {
    _test?.cancel();
    super.dispose();
  }

  Future<bool> _ensurePermission() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      setState(() => _error = 'شغّل خدمة الموقع (GPS) في الموبايل الأول.');
      return false;
    }
    var p = await Geolocator.checkPermission();
    if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
    if (p == LocationPermission.denied || p == LocationPermission.deniedForever) {
      setState(() => _error = 'التطبيق محتاج إذن الموقع علشان الأدوات دي تشتغل.');
      return false;
    }
    setState(() => _error = null);
    return true;
  }

  static const _settings = LocationSettings(accuracy: LocationAccuracy.best, distanceFilter: 0);

  Future<void> _toggleTest() async {
    if (_test != null) {
      await _test!.cancel();
      setState(() => _test = null);
      return;
    }
    if (!await _ensurePermission()) return;
    _accs.clear();
    setState(() {
      _test = Geolocator.getPositionStream(locationSettings: _settings).listen((p) => setState(() => _accs.add(p.accuracy)));
    });
  }

  Future<void> _record() async {
    if (_recording || !await _ensurePermission()) return;
    final fixes = <Position>[];
    final sub = Geolocator.getPositionStream(locationSettings: _settings).listen(fixes.add);
    setState(() {
      _recording = true;
      _left = 10;
      _status = '';
    });
    while (_left > 0) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted) break;
      setState(() => _left--);
    }
    await sub.cancel();
    if (!mounted) return;
    if (fixes.isEmpty) {
      setState(() {
        _recording = false;
        _status = 'مقدرناش ناخد أي قراية. جرّب تاني في مكان مفتوح.';
      });
      return;
    }
    // متوسط مرجّح بالدقة
    double sw = 0, la = 0, ln = 0;
    for (final f in fixes) {
      final w = 1 / math.pow(math.max(1, f.accuracy), 2);
      sw += w;
      la += f.latitude * w;
      ln += f.longitude * w;
    }
    final acc = fixes.map((f) => f.accuracy).reduce(math.min);
    await widget.store.record(_plantId, GeoPoint(la / sw, ln / sw, acc));
    if (!mounted) return;
    setState(() {
      _recording = false;
      _status = 'اتسجّل مكان ${plantsById[_plantId]!.name} بدقة ± ${arNum(acc)} م (من ${arNum(fixes.length)} قراية).';
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = NColors.of(context), rec = widget.store.recorded;
    final last = _accs.isEmpty ? null : _accs.last;
    final verdict = last == null
        ? 'اضغط "ابدأ الاختبار"'
        : last <= 5
            ? 'ممتازة: الكارت هيفتح أوتوماتيك'
            : last <= 10
                ? 'مقبولة: هيظهر أقرب ٣ نباتات'
                : 'ضعيفة: الزائر هيختار من القايمة';

    Widget panel(String title, String text, List<Widget> children) => Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(border: Border.all(color: c.line, width: 1.5), borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: display(19, weight: 600)),
            const SizedBox(height: 6),
            Text(text, style: TextStyle(fontSize: 15, color: c.muted)),
            const SizedBox(height: 12),
            ...children,
          ]),
        );

    Widget stat(String label, String value) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: c.paper, borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: TextStyle(fontSize: 13, color: c.muted)),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
            ]),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        backgroundColor: c.deep,
        foregroundColor: NColors.onDeep,
        title: Text('وضع الفريق', style: display(17, color: NColors.onDeep, weight: 600)),
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (_error != null)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Color.lerp(c.bg, NColors.sun, .22), borderRadius: BorderRadius.circular(12)),
            child: Text(_error!),
          ),
        panel('اختبار دقة الـ GPS', 'امشي في أماكن المعرض المختلفة وشوف الدقة في كل مكان. لو الدقة أقل من ٥ متر، الفتح الأوتوماتيك هيشتغل كويس.', [
          Wrap(crossAxisAlignment: WrapCrossAlignment.end, spacing: 12, children: [
            Text(last == null ? '—' : '± ${arNum(last)} م', style: display(44, height: 1)),
            Text(verdict),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            stat('أفضل قراية', _accs.isEmpty ? '—' : '${arNum(_accs.reduce(math.min))} م'),
            const SizedBox(width: 8),
            stat('المتوسط', _accs.isEmpty ? '—' : '${arNum(_accs.reduce((a, b) => a + b) / _accs.length)} م'),
            const SizedBox(width: 8),
            stat('عدد القرايات', arNum(_accs.length)),
          ]),
          const SizedBox(height: 12),
          FilledButton(onPressed: _toggleTest, child: Text(_test == null ? 'ابدأ الاختبار' : 'وقّف الاختبار')),
        ]),
        panel('تسجيل أماكن النباتات', 'اقف جنب النبتة بالظبط، اختارها، واضغط تسجيل. التطبيق هياخد قرايات لمدة ١٠ ثواني ويحسب متوسطها.', [
          DropdownButtonFormField<String>(
            initialValue: _plantId,
            decoration: InputDecoration(
              labelText: 'النبتة',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            items: [
              for (final p in plants) DropdownMenuItem(value: p.id, child: Text('${p.name}${rec.containsKey(p.id) ? '  ✓' : ''}')),
            ],
            onChanged: _recording ? null : (v) => setState(() => _plantId = v!),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _recording ? null : _record,
            child: Text(_recording ? 'اقف مكانك… ${arNum(_left)} ثواني' : 'سجّل المكان'),
          ),
          if (_status.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10), child: Text(_status)),
          const SizedBox(height: 12),
          if (rec.isEmpty)
            Text('لسه مفيش نباتات متسجلة.', style: TextStyle(color: c.muted))
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 18,
                columns: const [
                  DataColumn(label: Text('النبتة')),
                  DataColumn(label: Text('خط العرض'), numeric: true),
                  DataColumn(label: Text('خط الطول'), numeric: true),
                  DataColumn(label: Text('الدقة'), numeric: true),
                ],
                rows: [
                  for (final p in plants)
                    if (rec[p.id] case final g?)
                      DataRow(cells: [
                        DataCell(Text(p.shortName)),
                        DataCell(Text(g.lat.toStringAsFixed(6), textDirection: TextDirection.ltr)),
                        DataCell(Text(g.lng.toStringAsFixed(6), textDirection: TextDirection.ltr)),
                        DataCell(Text('±${(g.accuracy ?? 0).toStringAsFixed(1)}', textDirection: TextDirection.ltr)),
                      ]),
                ],
              ),
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: rec.isEmpty
                ? null
                : () async {
                    await Clipboard.setData(ClipboardData(text: widget.store.recordedJson()));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اتنسخت الأماكن. ابعتها للمطوّر يحطها في ملف البيانات.')));
                    }
                  },
            icon: const Icon(Icons.copy_rounded),
            label: const Text('انسخ الأماكن (JSON)'),
          ),
        ]),
      ]),
    );
  }
}
