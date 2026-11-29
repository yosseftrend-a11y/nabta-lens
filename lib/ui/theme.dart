import 'package:material_ui/material_ui.dart';

/// الألوان مؤقتة لحد ما نتفق مع المعهد على هويته.
class NColors {
  const NColors({
    required this.bg,
    required this.ink,
    required this.muted,
    required this.paper,
    required this.line,
    required this.leaf,
    required this.deep,
    required this.map,
    required this.path,
    required this.bedDim,
  });

  final Color bg, ink, muted, paper, line, leaf, deep, map, path;

  /// قد إيه ألوان الأحواض بتغمق بالليل (٠ = زي ما هي).
  final double bedDim;

  static const sun = Color(0xFFF2B705);
  static const soil = Color(0xFFC0643A);
  static const onDeep = Color(0xFFEEF6EF);
  static const good = Color(0xFF6BE28F);
  static const weak = Color(0xFFFF7A6B);

  static const light = NColors(
    bg: Color(0xFFFFFFFF),
    ink: Color(0xFF13261A),
    muted: Color(0xFF52665A),
    paper: Color(0xFFF2F6F1),
    line: Color(0xFFD6E2D8),
    leaf: Color(0xFF1F5C35),
    deep: Color(0xFF123D23),
    map: Color(0xFFEAF1E6),
    path: Color(0xFFFBF8EF),
    bedDim: 0,
  );

  static const dark = NColors(
    bg: Color(0xFF0C1610),
    ink: Color(0xFFE6EFE7),
    muted: Color(0xFF9DB1A3),
    paper: Color(0xFF13211A),
    line: Color(0xFF26382C),
    leaf: Color(0xFF7CC48F),
    deep: Color(0xFF0A2415),
    map: Color(0xFF14241A),
    path: Color(0xFF1D2C22),
    bedDim: .62,
  );

  static NColors of(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? dark : light;
}

const kText = 'Plex';
const kDisplay = 'Readex';

TextStyle display(double size, {Color? color, double weight = 700, double height = 1.2}) => TextStyle(
      fontFamily: kDisplay,
      fontSize: size,
      height: height,
      color: color,
      fontWeight: weight >= 650 ? FontWeight.w700 : FontWeight.w600,
      fontVariations: [FontVariation('wght', weight)],
    );

ThemeData buildTheme(Brightness b) {
  final c = b == Brightness.dark ? NColors.dark : NColors.light;
  final scheme = ColorScheme.fromSeed(seedColor: NColors.light.leaf, brightness: b).copyWith(
    primary: c.leaf,
    onPrimary: c.bg,
    surface: c.bg,
    onSurface: c.ink,
    secondary: NColors.sun,
    outline: c.line,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.bg,
    fontFamily: kText,
    textTheme: Typography.material2021(platform: TargetPlatform.android).englishLike.apply(
          fontFamily: kText,
          bodyColor: c.ink,
          displayColor: c.ink,
        ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: display(17, weight: 600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 48),
        foregroundColor: c.ink,
        side: BorderSide(color: c.line, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: display(15, weight: 600),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.bg,
      indicatorColor: c.leaf.withValues(alpha: .14),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(fontFamily: kText, fontSize: 13, fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400),
      ),
    ),
    dividerColor: c.line,
  );
}

/// أرقام عربية: 12 ← ١٢
String arNum(num n) {
  const d = '٠١٢٣٤٥٦٧٨٩';
  return n.round().toString().split('').map((ch) {
    final i = ch.codeUnitAt(0) - 48;
    return i >= 0 && i <= 9 ? d[i] : ch;
  }).join();
}

String meters(double d) => d < 1.5 ? 'جنبك' : '${arNum(d)} م';
