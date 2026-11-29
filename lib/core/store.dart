import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/plants.dart';

/// اللي بيتحفظ على الموبايل: أماكن النباتات اللي الفريق سجّلها، وهل الزائر شاف الترحيب.
class AppStore {
  AppStore._(this._prefs, this.recorded);

  final SharedPreferences _prefs;

  /// أماكن النباتات اللي اتسجّلت من وضع الفريق (id -> مكان).
  final Map<String, GeoPoint> recorded;

  static Future<AppStore> load() async {
    final prefs = await SharedPreferences.getInstance();
    final map = <String, GeoPoint>{};
    try {
      final raw = prefs.getString('geo');
      if (raw != null) {
        (jsonDecode(raw) as Map<String, dynamic>).forEach((k, v) => map[k] = GeoPoint.fromJson(v as Map<String, dynamic>));
      }
    } catch (_) {/* بيانات قديمة بايظة: نبدأ من الأول */}
    return AppStore._(prefs, map);
  }

  bool get seenWelcome => _prefs.getBool('seen') ?? false;
  Future<void> markWelcomeSeen() => _prefs.setBool('seen', true);

  /// المكان المتسجّل على الموبايل ده، وإلا المكان اللي في ملف البيانات.
  GeoPoint? geoOf(Plant p) => recorded[p.id] ?? p.geo;

  Future<void> record(String id, GeoPoint g) async {
    recorded[id] = g;
    await _prefs.setString('geo', jsonEncode(recorded.map((k, v) => MapEntry(k, v.toJson()))));
  }

  String recordedJson() =>
      const JsonEncoder.withIndent('  ').convert(recorded.map((k, v) => MapEntry(k, v.toJson())));
}
