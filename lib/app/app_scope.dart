import 'package:flutter/widgets.dart';

import '../data/refill_repository.dart';
import '../engine/refill_engine.dart';
import '../notify/platform_services.dart';

class AppServices {
  AppServices({required this.repo, required this.engine, required this.platform, this.logWidgetTaps});

  final RefillRepository repo;
  final RefillEngine engine;
  final PlatformServices platform;

  /// Logs widget taps that are still queued.
  final Future<void> Function()? logWidgetTaps;

  /// App start and resume: catch up on widget taps, then replan.
  Future<void> refreshDay() async {
    try {
      await logWidgetTaps?.call();
    } catch (_) {
      // They stay queued for the next start or resume.
    }
    await engine.replan();
    changed();
  }

  /// Bumped after every change; every [Loader] reloads.
  final refresh = ValueNotifier<int>(0);

  /// Set when a day-end notification is tapped; the home shell opens the sheet.
  final dayEndRequests = ValueNotifier<DateTime?>(null);

  void changed() => refresh.value++;
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<AppScope>()!.services;

  @override
  bool updateShouldNotify(AppScope oldWidget) => oldWidget.services != services;
}
