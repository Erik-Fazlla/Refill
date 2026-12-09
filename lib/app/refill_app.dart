import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/models.dart';
import '../features/history/history_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/supplements/supplements_screen.dart';
import '../features/today/day_end_sheet.dart';
import '../features/today/today_screen.dart';
import '../ui/loader.dart';
import '../ui/theme.dart';
import 'app_scope.dart';

class RefillApp extends StatelessWidget {
  const RefillApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) => AppScope(
    services: services,
    child: MaterialApp(
      title: 'Refill',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
      builder: (context, child) =>
          AnnotatedRegion<SystemUiOverlayStyle>(value: systemBarsFor(Theme.of(context).brightness), child: child!),
      home: Loader<RefillSettings?>(
        load: (s) => s.repo.loadSettings(),
        builder: (context, settings) =>
            settings == null ? OnboardingScreen(onDone: services.changed) : const HomeShell(),
      ),
    ),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  var _tab = 0;
  AppServices? _services;
  late final AppLifecycleListener _lifecycle;

  /// Keeps "next" current and picks up answers written by notification buttons.
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => _services?.changed());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final services = AppScope.of(context);
    if (!identical(services, _services)) {
      _services?.dayEndRequests.removeListener(_onDayEnd);
      _services = services..dayEndRequests.addListener(_onDayEnd);
      WidgetsBinding.instance.addPostFrameCallback((_) => _onDayEnd());
    }
  }

  Future<void> _onResume() async {
    await _services!.engine.replan();
    _services!.changed();
  }

  void _onDayEnd() {
    final day = _services!.dayEndRequests.value;
    if (day == null || !mounted) return;
    _services!.dayEndRequests.value = null;
    showDayEndSheet(context, day);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _tick.cancel();
    _services?.dayEndRequests.removeListener(_onDayEnd);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: IndexedStack(
        index: _tab,
        children: const [TodayScreen(), SupplementsScreen(), HistoryScreen(), SettingsScreen()],
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _tab,
      onDestinationSelected: (i) => setState(() => _tab = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.water_drop_outlined), label: 'Today'),
        NavigationDestination(icon: Icon(Icons.medication_outlined), label: 'Supplements'),
        NavigationDestination(icon: Icon(Icons.bar_chart_outlined), label: 'History'),
        NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Settings'),
      ],
    ),
  );
}
