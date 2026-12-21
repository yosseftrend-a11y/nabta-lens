import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'core/store.dart';
import 'core/voice.dart';
import 'core/tour_controller.dart';
import 'data/plants.dart';
import 'ui/plant_screen.dart';
import 'ui/plants_screen.dart';
import 'ui/team_screen.dart';
import 'ui/theme.dart';
import 'ui/tour_screen.dart';
import 'ui/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Voice.init();
  final store = await AppStore.load();
  runApp(NabtaApp(store: store));
}

class NabtaApp extends StatefulWidget {
  const NabtaApp({super.key, required this.store});
  final AppStore store;

  @override
  State<NabtaApp> createState() => _NabtaAppState();
}

class _NabtaAppState extends State<NabtaApp> {
  late final TourController _tour = TourController(widget.store);
  // شاشة الترحيب بتظهر مع كل فتحة للتطبيق
  bool _welcome = true;

  @override
  void initState() {
    super.initState();
    // لو إذن الموقع متاح من قبل، نبدأ نحدد المكان والزائر لسه على شاشة الترحيب
    _tour.warmUp();
  }

  @override
  void dispose() {
    _tour.dispose();
    super.dispose();
  }

  void _leaveWelcome({required bool demo}) {
    if (demo) {
      _tour.startDemo();
    } else if (!_tour.gpsRunning) {
      _tour.startGps();
    }
    setState(() => _welcome = false);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'نبتة',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar', 'EG'),
      supportedLocales: const [Locale('ar', 'EG')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: _welcome
          ? WelcomeScreen(onStart: () => _leaveWelcome(demo: false), onDemo: () => _leaveWelcome(demo: true))
          : HomeShell(controller: _tour, store: widget.store, onHome: () => setState(() => _welcome = true)),
    );
  }
}

/// الجولة + كل النباتات، بتبويبين تحت.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.controller, required this.store, this.onHome});
  final TourController controller;
  final AppStore store;
  final VoidCallback? onHome;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _tourKey = GlobalKey<TourScreenState>();
  int _tab = 0;
  bool _cardOpen = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller.mode == TourMode.none) widget.controller.startGps();
  }

  Future<void> _openPlant(String id, Offset from, {bool auto = false}) async {
    final c = widget.controller;
    // الكارت مبيفتحش لوحده غير والزائر على شاشة الجولة، ومفيش كارت تاني مفتوح
    if (_cardOpen || (auto && _tab != 0)) {
      if (auto) c.closed(id);
      return;
    }
    if (!auto) c.openedManually(id);
    if (auto) HapticFeedback.mediumImpact();
    _cardOpen = true;
    final result = await Navigator.of(context).push<PlantResult>(
      BloomRoute(center: from, builder: (_) => PlantScreen(plant: plantsById[id]!)),
    );
    _cardOpen = false;
    c.closed(id);
    if (result == PlantResult.showOnMap) {
      setState(() => _tab = 0);
      c.flash(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _tab, children: [
        TourScreen(key: _tourKey, controller: widget.controller, openPlant: _openPlant, onHome: widget.onHome),
        PlantsScreen(
          openPlant: _openPlant,
          openTeam: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => TeamScreen(store: widget.store)))
              .then((_) {
            // لو الفريق سجّل أماكن، الجولة الحقيقية تبدأ بيها
            if (widget.controller.hasRealLocations && widget.controller.mode != TourMode.gps) widget.controller.startGps();
          }),
        ),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.place_outlined), selectedIcon: Icon(Icons.place), label: 'الجولة'),
          NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view), label: 'كل النباتات'),
        ],
      ),
    );
  }
}
