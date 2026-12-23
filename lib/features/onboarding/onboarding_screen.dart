import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../core/labels.dart';
import '../../core/models.dart';
import '../../ui/bottle_gauge.dart';
import '../../ui/dialogs.dart';
import '../../ui/theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  var _step = 0;
  var _bottleMl = 750;
  var _goalMl = 2000;
  var _wake = 420;
  var _sleep = 1380;
  final _goal = TextEditingController(text: '2000');
  final _custom = TextEditingController();
  final _status = <String, bool>{};
  late final Future<bool> _xiaomi = AppScope.of(context).platform.isXiaomi();

  @override
  void dispose() {
    _goal.dispose();
    _custom.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final s = AppScope.of(context);
    await s.repo.saveSettings(
      RefillSettings(bottleMl: _bottleMl, goalMl: _goalMl, wakeMinute: _wake, sleepMinute: _sleep),
    );
    await s.engine.startDay();
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final steps = [_bottleStep, _goalStep, _dayStep, _permissionStep];
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(value: (_step + 1) / steps.length),
              const SizedBox(height: 32),
              Expanded(child: SingleChildScrollView(child: steps[_step](context))),
              Row(
                children: [
                  if (_step > 0) TextButton(onPressed: () => setState(() => _step--), child: const Text('Back')),
                  const Spacer(),
                  FilledButton(
                    onPressed: _step < steps.length - 1 ? () => setState(() => _step++) : _finish,
                    child: Text(_step < steps.length - 1 ? 'Next' : 'Start'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _title(BuildContext context, String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 8),
      Text(subtitle, style: TextStyle(color: context.colors.muted)),
      const SizedBox(height: 24),
    ],
  );

  Widget _bottleStep(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _title(context, 'How big is your bottle?', 'Refill counts your water one bottle at a time.'),
      Wrap(
        spacing: 8,
        children: [
          for (final ml in const [500, 750, 1000])
            ChoiceChip(
              label: Text('$ml ml'),
              selected: _bottleMl == ml && _custom.text.isEmpty,
              onSelected: (_) => setState(() {
                _custom.clear();
                _bottleMl = ml;
              }),
            ),
        ],
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _custom,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Other size', suffixText: 'ml'),
        onChanged: (v) => setState(() {
          final ml = int.tryParse(v);
          if (ml != null && ml >= 100 && ml <= 3000) _bottleMl = ml;
        }),
      ),
      const SizedBox(height: 32),
      // A live preview: the bottle grows with the chosen size.
      Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: 110 + (_bottleMl.clamp(250, 1500) - 250) / 1250 * 130),
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
          builder: (context, height, _) => BottleGauge(level: 1, width: height * 0.37, height: height),
        ),
      ),
      const SizedBox(height: 12),
      Center(
        child: Text(
          'One reminder every half bottle: ${_bottleMl ~/ 2} ml',
          style: TextStyle(color: context.colors.muted),
        ),
      ),
    ],
  );

  Widget _goalStep(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _title(
        context,
        'Daily goal',
        'A common guide is 30–35 ml per kg of body weight. It is a guide, not medical advice.',
      ),
      TextField(
        key: const Key('weight'),
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Your weight (optional)', suffixText: 'kg'),
        onChanged: (v) {
          final kg = int.tryParse(v);
          if (kg == null || kg < 30 || kg > 250) return;
          setState(() {
            _goalMl = suggestGoalMl(kg);
            _goal.text = '$_goalMl';
          });
        },
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _goal,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Goal', suffixText: 'ml'),
        onChanged: (v) {
          final ml = int.tryParse(v);
          if (ml != null && ml >= 500 && ml <= 6000) _goalMl = ml;
        },
      ),
    ],
  );

  Widget _dayStep(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _title(context, 'Your day', 'Reminders start 30 minutes after you wake and stop an hour before bed.'),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Wake up'),
        trailing: Text(minuteLabel(_wake)),
        onTap: () async {
          final m = await pickMinuteOfDay(context, _wake);
          if (m != null) setState(() => _wake = m);
        },
      ),
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Bedtime'),
        trailing: Text(minuteLabel(_sleep)),
        onTap: () async {
          final m = await pickMinuteOfDay(context, _sleep);
          if (m != null) setState(() => _sleep = m);
        },
      ),
    ],
  );

  Widget _permissionStep(BuildContext context) {
    final platform = AppScope.of(context).platform;
    Future<void> run(String key, Future<bool> Function() f) async {
      final ok = await f();
      if (mounted) setState(() => _status[key] = ok);
    }

    Widget button(String key, String label, Future<bool> Function() f) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: OutlinedButton.icon(
        onPressed: () => run(key, f),
        icon: Icon(_status[key] == true ? Icons.check : Icons.notifications_outlined),
        label: Text(label),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(context, 'Allow reminders', 'Refill only works if your phone lets it remind you on time.'),
        button('notifications', 'Allow notifications', platform.requestNotifications),
        button('exact', 'Allow exact timing', platform.requestExact),
        FutureBuilder<bool>(
          future: _xiaomi,
          builder: (context, snap) => snap.data != true
              ? const SizedBox.shrink()
              : Card(
                  margin: const EdgeInsets.only(top: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text('Xiaomi phones stop reminders unless you allow these two settings.'),
                        const SizedBox(height: 12),
                        OutlinedButton(onPressed: platform.openAutostart, child: const Text('Turn on autostart')),
                        OutlinedButton(
                          onPressed: platform.openBatterySettings,
                          child: const Text('No battery restrictions'),
                        ),
                        TextButton(
                          onPressed: platform.sendTestNotification,
                          child: const Text('Send test notification'),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
