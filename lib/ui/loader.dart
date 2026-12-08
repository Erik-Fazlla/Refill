import 'package:flutter/material.dart';

import '../app/app_scope.dart';

/// Loads data from the app services and reloads on every [AppServices.changed],
/// keeping the last result on screen while reloading.
class Loader<T> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder});

  final Future<T> Function(AppServices services) load;
  final Widget Function(BuildContext context, T data) builder;

  @override
  State<Loader<T>> createState() => _LoaderState<T>();
}

class _LoaderState<T> extends State<Loader<T>> {
  AppServices? _services;
  T? _data;
  var _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final services = AppScope.of(context);
    if (!identical(services, _services)) {
      _services?.refresh.removeListener(_reload);
      _services = services..refresh.addListener(_reload);
      _reload();
    }
  }

  var _generation = 0;
  var _failed = false;

  Future<void> _reload() async {
    final generation = ++_generation;
    try {
      final data = await widget.load(_services!);
      // A newer reload started meanwhile: its result wins.
      if (!mounted || generation != _generation) return;
      setState(() {
        _data = data;
        _loaded = true;
        _failed = false;
      });
    } catch (_) {
      if (mounted && generation == _generation && !_loaded) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _services?.refresh.removeListener(_reload);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _loaded
          ? widget.builder(context, _data as T)
          : _failed
              ? const Center(child: Text('Could not load. Reopen the app to try again.'))
              : const Center(child: CircularProgressIndicator());
}
