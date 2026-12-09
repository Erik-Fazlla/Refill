// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $SettingsTableTable extends SettingsTable with TableInfo<$SettingsTableTable, SettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _bottleMlMeta = const VerificationMeta('bottleMl');
  @override
  late final GeneratedColumn<int> bottleMl = GeneratedColumn<int>(
    'bottle_ml',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _goalMlMeta = const VerificationMeta('goalMl');
  @override
  late final GeneratedColumn<int> goalMl = GeneratedColumn<int>(
    'goal_ml',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _wakeMinuteMeta = const VerificationMeta('wakeMinute');
  @override
  late final GeneratedColumn<int> wakeMinute = GeneratedColumn<int>(
    'wake_minute',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sleepMinuteMeta = const VerificationMeta('sleepMinute');
  @override
  late final GeneratedColumn<int> sleepMinute = GeneratedColumn<int>(
    'sleep_minute',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _snoozeMinutesMeta = const VerificationMeta('snoozeMinutes');
  @override
  late final GeneratedColumn<int> snoozeMinutes = GeneratedColumn<int>(
    'snooze_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(30),
  );
  static const VerificationMeta _weightKgMeta = const VerificationMeta('weightKg');
  @override
  late final GeneratedColumn<int> weightKg = GeneratedColumn<int>(
    'weight_kg',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('ml'),
  );
  static const VerificationMeta _remindersEnabledMeta = const VerificationMeta('remindersEnabled');
  @override
  late final GeneratedColumn<bool> remindersEnabled = GeneratedColumn<bool>(
    'reminders_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("reminders_enabled" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _quietUntilMeta = const VerificationMeta('quietUntil');
  @override
  late final GeneratedColumn<DateTime> quietUntil = GeneratedColumn<DateTime>(
    'quiet_until',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _onlyWhenBehindMeta = const VerificationMeta('onlyWhenBehind');
  @override
  late final GeneratedColumn<bool> onlyWhenBehind = GeneratedColumn<bool>(
    'only_when_behind',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("only_when_behind" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _reminderBudgetMeta = const VerificationMeta('reminderBudget');
  @override
  late final GeneratedColumn<int> reminderBudget = GeneratedColumn<int>(
    'reminder_budget',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _healthSyncMeta = const VerificationMeta('healthSync');
  @override
  late final GeneratedColumn<bool> healthSync = GeneratedColumn<bool>(
    'health_sync',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("health_sync" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _healthSyncedIdMeta = const VerificationMeta('healthSyncedId');
  @override
  late final GeneratedColumn<int> healthSyncedId = GeneratedColumn<int>(
    'health_synced_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _markHeightCmMeta = const VerificationMeta('markHeightCm');
  @override
  late final GeneratedColumn<int> markHeightCm = GeneratedColumn<int>(
    'mark_height_cm',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(20),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    bottleMl,
    goalMl,
    wakeMinute,
    sleepMinute,
    snoozeMinutes,
    weightKg,
    unit,
    remindersEnabled,
    quietUntil,
    onlyWhenBehind,
    reminderBudget,
    healthSync,
    healthSyncedId,
    markHeightCm,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(Insertable<SettingsRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('bottle_ml')) {
      context.handle(_bottleMlMeta, bottleMl.isAcceptableOrUnknown(data['bottle_ml']!, _bottleMlMeta));
    } else if (isInserting) {
      context.missing(_bottleMlMeta);
    }
    if (data.containsKey('goal_ml')) {
      context.handle(_goalMlMeta, goalMl.isAcceptableOrUnknown(data['goal_ml']!, _goalMlMeta));
    } else if (isInserting) {
      context.missing(_goalMlMeta);
    }
    if (data.containsKey('wake_minute')) {
      context.handle(_wakeMinuteMeta, wakeMinute.isAcceptableOrUnknown(data['wake_minute']!, _wakeMinuteMeta));
    } else if (isInserting) {
      context.missing(_wakeMinuteMeta);
    }
    if (data.containsKey('sleep_minute')) {
      context.handle(_sleepMinuteMeta, sleepMinute.isAcceptableOrUnknown(data['sleep_minute']!, _sleepMinuteMeta));
    } else if (isInserting) {
      context.missing(_sleepMinuteMeta);
    }
    if (data.containsKey('snooze_minutes')) {
      context.handle(
        _snoozeMinutesMeta,
        snoozeMinutes.isAcceptableOrUnknown(data['snooze_minutes']!, _snoozeMinutesMeta),
      );
    }
    if (data.containsKey('weight_kg')) {
      context.handle(_weightKgMeta, weightKg.isAcceptableOrUnknown(data['weight_kg']!, _weightKgMeta));
    }
    if (data.containsKey('unit')) {
      context.handle(_unitMeta, unit.isAcceptableOrUnknown(data['unit']!, _unitMeta));
    }
    if (data.containsKey('reminders_enabled')) {
      context.handle(
        _remindersEnabledMeta,
        remindersEnabled.isAcceptableOrUnknown(data['reminders_enabled']!, _remindersEnabledMeta),
      );
    }
    if (data.containsKey('quiet_until')) {
      context.handle(_quietUntilMeta, quietUntil.isAcceptableOrUnknown(data['quiet_until']!, _quietUntilMeta));
    }
    if (data.containsKey('only_when_behind')) {
      context.handle(
        _onlyWhenBehindMeta,
        onlyWhenBehind.isAcceptableOrUnknown(data['only_when_behind']!, _onlyWhenBehindMeta),
      );
    }
    if (data.containsKey('reminder_budget')) {
      context.handle(
        _reminderBudgetMeta,
        reminderBudget.isAcceptableOrUnknown(data['reminder_budget']!, _reminderBudgetMeta),
      );
    }
    if (data.containsKey('health_sync')) {
      context.handle(_healthSyncMeta, healthSync.isAcceptableOrUnknown(data['health_sync']!, _healthSyncMeta));
    }
    if (data.containsKey('health_synced_id')) {
      context.handle(
        _healthSyncedIdMeta,
        healthSyncedId.isAcceptableOrUnknown(data['health_synced_id']!, _healthSyncedIdMeta),
      );
    }
    if (data.containsKey('mark_height_cm')) {
      context.handle(_markHeightCmMeta, markHeightCm.isAcceptableOrUnknown(data['mark_height_cm']!, _markHeightCmMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingsRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      bottleMl: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}bottle_ml'])!,
      goalMl: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}goal_ml'])!,
      wakeMinute: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}wake_minute'])!,
      sleepMinute: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sleep_minute'])!,
      snoozeMinutes: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}snooze_minutes'])!,
      weightKg: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}weight_kg']),
      unit: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}unit'])!,
      remindersEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reminders_enabled'],
      )!,
      quietUntil: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}quiet_until']),
      onlyWhenBehind: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}only_when_behind'])!,
      reminderBudget: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}reminder_budget']),
      healthSync: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}health_sync'])!,
      healthSyncedId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}health_synced_id'])!,
      markHeightCm: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}mark_height_cm'])!,
    );
  }

  @override
  $SettingsTableTable createAlias(String alias) {
    return $SettingsTableTable(attachedDatabase, alias);
  }
}

class SettingsRow extends DataClass implements Insertable<SettingsRow> {
  final int id;
  final int bottleMl;
  final int goalMl;
  final int wakeMinute;
  final int sleepMinute;
  final int snoozeMinutes;
  final int? weightKg;
  final String unit;
  final bool remindersEnabled;
  final DateTime? quietUntil;

  /// v3: remind only when behind the ideal pace.
  final bool onlyWhenBehind;

  /// v3: most water reminders a day; null means no limit.
  final int? reminderBudget;

  /// v3: write intake to Health Connect, and the last intake id sent.
  final bool healthSync;
  final int healthSyncedId;

  /// v3: water height of the real bottle, for printed time marks.
  final int markHeightCm;
  const SettingsRow({
    required this.id,
    required this.bottleMl,
    required this.goalMl,
    required this.wakeMinute,
    required this.sleepMinute,
    required this.snoozeMinutes,
    this.weightKg,
    required this.unit,
    required this.remindersEnabled,
    this.quietUntil,
    required this.onlyWhenBehind,
    this.reminderBudget,
    required this.healthSync,
    required this.healthSyncedId,
    required this.markHeightCm,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['bottle_ml'] = Variable<int>(bottleMl);
    map['goal_ml'] = Variable<int>(goalMl);
    map['wake_minute'] = Variable<int>(wakeMinute);
    map['sleep_minute'] = Variable<int>(sleepMinute);
    map['snooze_minutes'] = Variable<int>(snoozeMinutes);
    if (!nullToAbsent || weightKg != null) {
      map['weight_kg'] = Variable<int>(weightKg);
    }
    map['unit'] = Variable<String>(unit);
    map['reminders_enabled'] = Variable<bool>(remindersEnabled);
    if (!nullToAbsent || quietUntil != null) {
      map['quiet_until'] = Variable<DateTime>(quietUntil);
    }
    map['only_when_behind'] = Variable<bool>(onlyWhenBehind);
    if (!nullToAbsent || reminderBudget != null) {
      map['reminder_budget'] = Variable<int>(reminderBudget);
    }
    map['health_sync'] = Variable<bool>(healthSync);
    map['health_synced_id'] = Variable<int>(healthSyncedId);
    map['mark_height_cm'] = Variable<int>(markHeightCm);
    return map;
  }

  SettingsTableCompanion toCompanion(bool nullToAbsent) {
    return SettingsTableCompanion(
      id: Value(id),
      bottleMl: Value(bottleMl),
      goalMl: Value(goalMl),
      wakeMinute: Value(wakeMinute),
      sleepMinute: Value(sleepMinute),
      snoozeMinutes: Value(snoozeMinutes),
      weightKg: weightKg == null && nullToAbsent ? const Value.absent() : Value(weightKg),
      unit: Value(unit),
      remindersEnabled: Value(remindersEnabled),
      quietUntil: quietUntil == null && nullToAbsent ? const Value.absent() : Value(quietUntil),
      onlyWhenBehind: Value(onlyWhenBehind),
      reminderBudget: reminderBudget == null && nullToAbsent ? const Value.absent() : Value(reminderBudget),
      healthSync: Value(healthSync),
      healthSyncedId: Value(healthSyncedId),
      markHeightCm: Value(markHeightCm),
    );
  }

  factory SettingsRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingsRow(
      id: serializer.fromJson<int>(json['id']),
      bottleMl: serializer.fromJson<int>(json['bottleMl']),
      goalMl: serializer.fromJson<int>(json['goalMl']),
      wakeMinute: serializer.fromJson<int>(json['wakeMinute']),
      sleepMinute: serializer.fromJson<int>(json['sleepMinute']),
      snoozeMinutes: serializer.fromJson<int>(json['snoozeMinutes']),
      weightKg: serializer.fromJson<int?>(json['weightKg']),
      unit: serializer.fromJson<String>(json['unit']),
      remindersEnabled: serializer.fromJson<bool>(json['remindersEnabled']),
      quietUntil: serializer.fromJson<DateTime?>(json['quietUntil']),
      onlyWhenBehind: serializer.fromJson<bool>(json['onlyWhenBehind']),
      reminderBudget: serializer.fromJson<int?>(json['reminderBudget']),
      healthSync: serializer.fromJson<bool>(json['healthSync']),
      healthSyncedId: serializer.fromJson<int>(json['healthSyncedId']),
      markHeightCm: serializer.fromJson<int>(json['markHeightCm']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'bottleMl': serializer.toJson<int>(bottleMl),
      'goalMl': serializer.toJson<int>(goalMl),
      'wakeMinute': serializer.toJson<int>(wakeMinute),
      'sleepMinute': serializer.toJson<int>(sleepMinute),
      'snoozeMinutes': serializer.toJson<int>(snoozeMinutes),
      'weightKg': serializer.toJson<int?>(weightKg),
      'unit': serializer.toJson<String>(unit),
      'remindersEnabled': serializer.toJson<bool>(remindersEnabled),
      'quietUntil': serializer.toJson<DateTime?>(quietUntil),
      'onlyWhenBehind': serializer.toJson<bool>(onlyWhenBehind),
      'reminderBudget': serializer.toJson<int?>(reminderBudget),
      'healthSync': serializer.toJson<bool>(healthSync),
      'healthSyncedId': serializer.toJson<int>(healthSyncedId),
      'markHeightCm': serializer.toJson<int>(markHeightCm),
    };
  }

  SettingsRow copyWith({
    int? id,
    int? bottleMl,
    int? goalMl,
    int? wakeMinute,
    int? sleepMinute,
    int? snoozeMinutes,
    Value<int?> weightKg = const Value.absent(),
    String? unit,
    bool? remindersEnabled,
    Value<DateTime?> quietUntil = const Value.absent(),
    bool? onlyWhenBehind,
    Value<int?> reminderBudget = const Value.absent(),
    bool? healthSync,
    int? healthSyncedId,
    int? markHeightCm,
  }) => SettingsRow(
    id: id ?? this.id,
    bottleMl: bottleMl ?? this.bottleMl,
    goalMl: goalMl ?? this.goalMl,
    wakeMinute: wakeMinute ?? this.wakeMinute,
    sleepMinute: sleepMinute ?? this.sleepMinute,
    snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
    weightKg: weightKg.present ? weightKg.value : this.weightKg,
    unit: unit ?? this.unit,
    remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    quietUntil: quietUntil.present ? quietUntil.value : this.quietUntil,
    onlyWhenBehind: onlyWhenBehind ?? this.onlyWhenBehind,
    reminderBudget: reminderBudget.present ? reminderBudget.value : this.reminderBudget,
    healthSync: healthSync ?? this.healthSync,
    healthSyncedId: healthSyncedId ?? this.healthSyncedId,
    markHeightCm: markHeightCm ?? this.markHeightCm,
  );
  SettingsRow copyWithCompanion(SettingsTableCompanion data) {
    return SettingsRow(
      id: data.id.present ? data.id.value : this.id,
      bottleMl: data.bottleMl.present ? data.bottleMl.value : this.bottleMl,
      goalMl: data.goalMl.present ? data.goalMl.value : this.goalMl,
      wakeMinute: data.wakeMinute.present ? data.wakeMinute.value : this.wakeMinute,
      sleepMinute: data.sleepMinute.present ? data.sleepMinute.value : this.sleepMinute,
      snoozeMinutes: data.snoozeMinutes.present ? data.snoozeMinutes.value : this.snoozeMinutes,
      weightKg: data.weightKg.present ? data.weightKg.value : this.weightKg,
      unit: data.unit.present ? data.unit.value : this.unit,
      remindersEnabled: data.remindersEnabled.present ? data.remindersEnabled.value : this.remindersEnabled,
      quietUntil: data.quietUntil.present ? data.quietUntil.value : this.quietUntil,
      onlyWhenBehind: data.onlyWhenBehind.present ? data.onlyWhenBehind.value : this.onlyWhenBehind,
      reminderBudget: data.reminderBudget.present ? data.reminderBudget.value : this.reminderBudget,
      healthSync: data.healthSync.present ? data.healthSync.value : this.healthSync,
      healthSyncedId: data.healthSyncedId.present ? data.healthSyncedId.value : this.healthSyncedId,
      markHeightCm: data.markHeightCm.present ? data.markHeightCm.value : this.markHeightCm,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingsRow(')
          ..write('id: $id, ')
          ..write('bottleMl: $bottleMl, ')
          ..write('goalMl: $goalMl, ')
          ..write('wakeMinute: $wakeMinute, ')
          ..write('sleepMinute: $sleepMinute, ')
          ..write('snoozeMinutes: $snoozeMinutes, ')
          ..write('weightKg: $weightKg, ')
          ..write('unit: $unit, ')
          ..write('remindersEnabled: $remindersEnabled, ')
          ..write('quietUntil: $quietUntil, ')
          ..write('onlyWhenBehind: $onlyWhenBehind, ')
          ..write('reminderBudget: $reminderBudget, ')
          ..write('healthSync: $healthSync, ')
          ..write('healthSyncedId: $healthSyncedId, ')
          ..write('markHeightCm: $markHeightCm')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    bottleMl,
    goalMl,
    wakeMinute,
    sleepMinute,
    snoozeMinutes,
    weightKg,
    unit,
    remindersEnabled,
    quietUntil,
    onlyWhenBehind,
    reminderBudget,
    healthSync,
    healthSyncedId,
    markHeightCm,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingsRow &&
          other.id == this.id &&
          other.bottleMl == this.bottleMl &&
          other.goalMl == this.goalMl &&
          other.wakeMinute == this.wakeMinute &&
          other.sleepMinute == this.sleepMinute &&
          other.snoozeMinutes == this.snoozeMinutes &&
          other.weightKg == this.weightKg &&
          other.unit == this.unit &&
          other.remindersEnabled == this.remindersEnabled &&
          other.quietUntil == this.quietUntil &&
          other.onlyWhenBehind == this.onlyWhenBehind &&
          other.reminderBudget == this.reminderBudget &&
          other.healthSync == this.healthSync &&
          other.healthSyncedId == this.healthSyncedId &&
          other.markHeightCm == this.markHeightCm);
}

class SettingsTableCompanion extends UpdateCompanion<SettingsRow> {
  final Value<int> id;
  final Value<int> bottleMl;
  final Value<int> goalMl;
  final Value<int> wakeMinute;
  final Value<int> sleepMinute;
  final Value<int> snoozeMinutes;
  final Value<int?> weightKg;
  final Value<String> unit;
  final Value<bool> remindersEnabled;
  final Value<DateTime?> quietUntil;
  final Value<bool> onlyWhenBehind;
  final Value<int?> reminderBudget;
  final Value<bool> healthSync;
  final Value<int> healthSyncedId;
  final Value<int> markHeightCm;
  const SettingsTableCompanion({
    this.id = const Value.absent(),
    this.bottleMl = const Value.absent(),
    this.goalMl = const Value.absent(),
    this.wakeMinute = const Value.absent(),
    this.sleepMinute = const Value.absent(),
    this.snoozeMinutes = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.unit = const Value.absent(),
    this.remindersEnabled = const Value.absent(),
    this.quietUntil = const Value.absent(),
    this.onlyWhenBehind = const Value.absent(),
    this.reminderBudget = const Value.absent(),
    this.healthSync = const Value.absent(),
    this.healthSyncedId = const Value.absent(),
    this.markHeightCm = const Value.absent(),
  });
  SettingsTableCompanion.insert({
    this.id = const Value.absent(),
    required int bottleMl,
    required int goalMl,
    required int wakeMinute,
    required int sleepMinute,
    this.snoozeMinutes = const Value.absent(),
    this.weightKg = const Value.absent(),
    this.unit = const Value.absent(),
    this.remindersEnabled = const Value.absent(),
    this.quietUntil = const Value.absent(),
    this.onlyWhenBehind = const Value.absent(),
    this.reminderBudget = const Value.absent(),
    this.healthSync = const Value.absent(),
    this.healthSyncedId = const Value.absent(),
    this.markHeightCm = const Value.absent(),
  }) : bottleMl = Value(bottleMl),
       goalMl = Value(goalMl),
       wakeMinute = Value(wakeMinute),
       sleepMinute = Value(sleepMinute);
  static Insertable<SettingsRow> custom({
    Expression<int>? id,
    Expression<int>? bottleMl,
    Expression<int>? goalMl,
    Expression<int>? wakeMinute,
    Expression<int>? sleepMinute,
    Expression<int>? snoozeMinutes,
    Expression<int>? weightKg,
    Expression<String>? unit,
    Expression<bool>? remindersEnabled,
    Expression<DateTime>? quietUntil,
    Expression<bool>? onlyWhenBehind,
    Expression<int>? reminderBudget,
    Expression<bool>? healthSync,
    Expression<int>? healthSyncedId,
    Expression<int>? markHeightCm,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bottleMl != null) 'bottle_ml': bottleMl,
      if (goalMl != null) 'goal_ml': goalMl,
      if (wakeMinute != null) 'wake_minute': wakeMinute,
      if (sleepMinute != null) 'sleep_minute': sleepMinute,
      if (snoozeMinutes != null) 'snooze_minutes': snoozeMinutes,
      if (weightKg != null) 'weight_kg': weightKg,
      if (unit != null) 'unit': unit,
      if (remindersEnabled != null) 'reminders_enabled': remindersEnabled,
      if (quietUntil != null) 'quiet_until': quietUntil,
      if (onlyWhenBehind != null) 'only_when_behind': onlyWhenBehind,
      if (reminderBudget != null) 'reminder_budget': reminderBudget,
      if (healthSync != null) 'health_sync': healthSync,
      if (healthSyncedId != null) 'health_synced_id': healthSyncedId,
      if (markHeightCm != null) 'mark_height_cm': markHeightCm,
    });
  }

  SettingsTableCompanion copyWith({
    Value<int>? id,
    Value<int>? bottleMl,
    Value<int>? goalMl,
    Value<int>? wakeMinute,
    Value<int>? sleepMinute,
    Value<int>? snoozeMinutes,
    Value<int?>? weightKg,
    Value<String>? unit,
    Value<bool>? remindersEnabled,
    Value<DateTime?>? quietUntil,
    Value<bool>? onlyWhenBehind,
    Value<int?>? reminderBudget,
    Value<bool>? healthSync,
    Value<int>? healthSyncedId,
    Value<int>? markHeightCm,
  }) {
    return SettingsTableCompanion(
      id: id ?? this.id,
      bottleMl: bottleMl ?? this.bottleMl,
      goalMl: goalMl ?? this.goalMl,
      wakeMinute: wakeMinute ?? this.wakeMinute,
      sleepMinute: sleepMinute ?? this.sleepMinute,
      snoozeMinutes: snoozeMinutes ?? this.snoozeMinutes,
      weightKg: weightKg ?? this.weightKg,
      unit: unit ?? this.unit,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      quietUntil: quietUntil ?? this.quietUntil,
      onlyWhenBehind: onlyWhenBehind ?? this.onlyWhenBehind,
      reminderBudget: reminderBudget ?? this.reminderBudget,
      healthSync: healthSync ?? this.healthSync,
      healthSyncedId: healthSyncedId ?? this.healthSyncedId,
      markHeightCm: markHeightCm ?? this.markHeightCm,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (bottleMl.present) {
      map['bottle_ml'] = Variable<int>(bottleMl.value);
    }
    if (goalMl.present) {
      map['goal_ml'] = Variable<int>(goalMl.value);
    }
    if (wakeMinute.present) {
      map['wake_minute'] = Variable<int>(wakeMinute.value);
    }
    if (sleepMinute.present) {
      map['sleep_minute'] = Variable<int>(sleepMinute.value);
    }
    if (snoozeMinutes.present) {
      map['snooze_minutes'] = Variable<int>(snoozeMinutes.value);
    }
    if (weightKg.present) {
      map['weight_kg'] = Variable<int>(weightKg.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (remindersEnabled.present) {
      map['reminders_enabled'] = Variable<bool>(remindersEnabled.value);
    }
    if (quietUntil.present) {
      map['quiet_until'] = Variable<DateTime>(quietUntil.value);
    }
    if (onlyWhenBehind.present) {
      map['only_when_behind'] = Variable<bool>(onlyWhenBehind.value);
    }
    if (reminderBudget.present) {
      map['reminder_budget'] = Variable<int>(reminderBudget.value);
    }
    if (healthSync.present) {
      map['health_sync'] = Variable<bool>(healthSync.value);
    }
    if (healthSyncedId.present) {
      map['health_synced_id'] = Variable<int>(healthSyncedId.value);
    }
    if (markHeightCm.present) {
      map['mark_height_cm'] = Variable<int>(markHeightCm.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsTableCompanion(')
          ..write('id: $id, ')
          ..write('bottleMl: $bottleMl, ')
          ..write('goalMl: $goalMl, ')
          ..write('wakeMinute: $wakeMinute, ')
          ..write('sleepMinute: $sleepMinute, ')
          ..write('snoozeMinutes: $snoozeMinutes, ')
          ..write('weightKg: $weightKg, ')
          ..write('unit: $unit, ')
          ..write('remindersEnabled: $remindersEnabled, ')
          ..write('quietUntil: $quietUntil, ')
          ..write('onlyWhenBehind: $onlyWhenBehind, ')
          ..write('reminderBudget: $reminderBudget, ')
          ..write('healthSync: $healthSync, ')
          ..write('healthSyncedId: $healthSyncedId, ')
          ..write('markHeightCm: $markHeightCm')
          ..write(')'))
        .toString();
  }
}

class $IntakeEntriesTable extends IntakeEntries with TableInfo<$IntakeEntriesTable, IntakeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $IntakeEntriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _logicalDayMeta = const VerificationMeta('logicalDay');
  @override
  late final GeneratedColumn<int> logicalDay = GeneratedColumn<int>(
    'logical_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mlMeta = const VerificationMeta('ml');
  @override
  late final GeneratedColumn<int> ml = GeneratedColumn<int>(
    'ml',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<IntakeSource, String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<IntakeSource>($IntakeEntriesTable.$convertersource);
  static const VerificationMeta _bottleLevelAfterMeta = const VerificationMeta('bottleLevelAfter');
  @override
  late final GeneratedColumn<double> bottleLevelAfter = GeneratedColumn<double>(
    'bottle_level_after',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, logicalDay, at, ml, source, bottleLevelAfter];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'intake_entries';
  @override
  VerificationContext validateIntegrity(Insertable<IntakeRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('logical_day')) {
      context.handle(_logicalDayMeta, logicalDay.isAcceptableOrUnknown(data['logical_day']!, _logicalDayMeta));
    } else if (isInserting) {
      context.missing(_logicalDayMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('ml')) {
      context.handle(_mlMeta, ml.isAcceptableOrUnknown(data['ml']!, _mlMeta));
    } else if (isInserting) {
      context.missing(_mlMeta);
    }
    if (data.containsKey('bottle_level_after')) {
      context.handle(
        _bottleLevelAfterMeta,
        bottleLevelAfter.isAcceptableOrUnknown(data['bottle_level_after']!, _bottleLevelAfterMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  IntakeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return IntakeRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      logicalDay: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}logical_day'])!,
      at: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}at'])!,
      ml: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}ml'])!,
      source: $IntakeEntriesTable.$convertersource.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      ),
      bottleLevelAfter: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}bottle_level_after'],
      ),
    );
  }

  @override
  $IntakeEntriesTable createAlias(String alias) {
    return $IntakeEntriesTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<IntakeSource, String, String> $convertersource = const EnumNameConverter<IntakeSource>(
    IntakeSource.values,
  );
}

class IntakeRow extends DataClass implements Insertable<IntakeRow> {
  final int id;

  /// [dayKey] of the logical day (yyyymmdd), stable across timezone changes.
  final int logicalDay;
  final DateTime at;
  final int ml;
  final IntakeSource source;
  final double? bottleLevelAfter;
  const IntakeRow({
    required this.id,
    required this.logicalDay,
    required this.at,
    required this.ml,
    required this.source,
    this.bottleLevelAfter,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['logical_day'] = Variable<int>(logicalDay);
    map['at'] = Variable<DateTime>(at);
    map['ml'] = Variable<int>(ml);
    {
      map['source'] = Variable<String>($IntakeEntriesTable.$convertersource.toSql(source));
    }
    if (!nullToAbsent || bottleLevelAfter != null) {
      map['bottle_level_after'] = Variable<double>(bottleLevelAfter);
    }
    return map;
  }

  IntakeEntriesCompanion toCompanion(bool nullToAbsent) {
    return IntakeEntriesCompanion(
      id: Value(id),
      logicalDay: Value(logicalDay),
      at: Value(at),
      ml: Value(ml),
      source: Value(source),
      bottleLevelAfter: bottleLevelAfter == null && nullToAbsent ? const Value.absent() : Value(bottleLevelAfter),
    );
  }

  factory IntakeRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return IntakeRow(
      id: serializer.fromJson<int>(json['id']),
      logicalDay: serializer.fromJson<int>(json['logicalDay']),
      at: serializer.fromJson<DateTime>(json['at']),
      ml: serializer.fromJson<int>(json['ml']),
      source: $IntakeEntriesTable.$convertersource.fromJson(serializer.fromJson<String>(json['source'])),
      bottleLevelAfter: serializer.fromJson<double?>(json['bottleLevelAfter']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'logicalDay': serializer.toJson<int>(logicalDay),
      'at': serializer.toJson<DateTime>(at),
      'ml': serializer.toJson<int>(ml),
      'source': serializer.toJson<String>($IntakeEntriesTable.$convertersource.toJson(source)),
      'bottleLevelAfter': serializer.toJson<double?>(bottleLevelAfter),
    };
  }

  IntakeRow copyWith({
    int? id,
    int? logicalDay,
    DateTime? at,
    int? ml,
    IntakeSource? source,
    Value<double?> bottleLevelAfter = const Value.absent(),
  }) => IntakeRow(
    id: id ?? this.id,
    logicalDay: logicalDay ?? this.logicalDay,
    at: at ?? this.at,
    ml: ml ?? this.ml,
    source: source ?? this.source,
    bottleLevelAfter: bottleLevelAfter.present ? bottleLevelAfter.value : this.bottleLevelAfter,
  );
  IntakeRow copyWithCompanion(IntakeEntriesCompanion data) {
    return IntakeRow(
      id: data.id.present ? data.id.value : this.id,
      logicalDay: data.logicalDay.present ? data.logicalDay.value : this.logicalDay,
      at: data.at.present ? data.at.value : this.at,
      ml: data.ml.present ? data.ml.value : this.ml,
      source: data.source.present ? data.source.value : this.source,
      bottleLevelAfter: data.bottleLevelAfter.present ? data.bottleLevelAfter.value : this.bottleLevelAfter,
    );
  }

  @override
  String toString() {
    return (StringBuffer('IntakeRow(')
          ..write('id: $id, ')
          ..write('logicalDay: $logicalDay, ')
          ..write('at: $at, ')
          ..write('ml: $ml, ')
          ..write('source: $source, ')
          ..write('bottleLevelAfter: $bottleLevelAfter')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, logicalDay, at, ml, source, bottleLevelAfter);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is IntakeRow &&
          other.id == this.id &&
          other.logicalDay == this.logicalDay &&
          other.at == this.at &&
          other.ml == this.ml &&
          other.source == this.source &&
          other.bottleLevelAfter == this.bottleLevelAfter);
}

class IntakeEntriesCompanion extends UpdateCompanion<IntakeRow> {
  final Value<int> id;
  final Value<int> logicalDay;
  final Value<DateTime> at;
  final Value<int> ml;
  final Value<IntakeSource> source;
  final Value<double?> bottleLevelAfter;
  const IntakeEntriesCompanion({
    this.id = const Value.absent(),
    this.logicalDay = const Value.absent(),
    this.at = const Value.absent(),
    this.ml = const Value.absent(),
    this.source = const Value.absent(),
    this.bottleLevelAfter = const Value.absent(),
  });
  IntakeEntriesCompanion.insert({
    this.id = const Value.absent(),
    required int logicalDay,
    required DateTime at,
    required int ml,
    required IntakeSource source,
    this.bottleLevelAfter = const Value.absent(),
  }) : logicalDay = Value(logicalDay),
       at = Value(at),
       ml = Value(ml),
       source = Value(source);
  static Insertable<IntakeRow> custom({
    Expression<int>? id,
    Expression<int>? logicalDay,
    Expression<DateTime>? at,
    Expression<int>? ml,
    Expression<String>? source,
    Expression<double>? bottleLevelAfter,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (logicalDay != null) 'logical_day': logicalDay,
      if (at != null) 'at': at,
      if (ml != null) 'ml': ml,
      if (source != null) 'source': source,
      if (bottleLevelAfter != null) 'bottle_level_after': bottleLevelAfter,
    });
  }

  IntakeEntriesCompanion copyWith({
    Value<int>? id,
    Value<int>? logicalDay,
    Value<DateTime>? at,
    Value<int>? ml,
    Value<IntakeSource>? source,
    Value<double?>? bottleLevelAfter,
  }) {
    return IntakeEntriesCompanion(
      id: id ?? this.id,
      logicalDay: logicalDay ?? this.logicalDay,
      at: at ?? this.at,
      ml: ml ?? this.ml,
      source: source ?? this.source,
      bottleLevelAfter: bottleLevelAfter ?? this.bottleLevelAfter,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (logicalDay.present) {
      map['logical_day'] = Variable<int>(logicalDay.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (ml.present) {
      map['ml'] = Variable<int>(ml.value);
    }
    if (source.present) {
      map['source'] = Variable<String>($IntakeEntriesTable.$convertersource.toSql(source.value));
    }
    if (bottleLevelAfter.present) {
      map['bottle_level_after'] = Variable<double>(bottleLevelAfter.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('IntakeEntriesCompanion(')
          ..write('id: $id, ')
          ..write('logicalDay: $logicalDay, ')
          ..write('at: $at, ')
          ..write('ml: $ml, ')
          ..write('source: $source, ')
          ..write('bottleLevelAfter: $bottleLevelAfter')
          ..write(')'))
        .toString();
  }
}

class $SupplementsTable extends Supplements with TableInfo<$SupplementsTable, SupplementRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SupplementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _doseMeta = const VerificationMeta('dose');
  @override
  late final GeneratedColumn<String> dose = GeneratedColumn<String>(
    'dose',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _minuteOfDayMeta = const VerificationMeta('minuteOfDay');
  @override
  late final GeneratedColumn<int> minuteOfDay = GeneratedColumn<int>(
    'minute_of_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _weekdaysMaskMeta = const VerificationMeta('weekdaysMask');
  @override
  late final GeneratedColumn<int> weekdaysMask = GeneratedColumn<int>(
    'weekdays_mask',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _stockMeta = const VerificationMeta('stock');
  @override
  late final GeneratedColumn<int> stock = GeneratedColumn<int>(
    'stock',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _warnAtMeta = const VerificationMeta('warnAt');
  @override
  late final GeneratedColumn<int> warnAt = GeneratedColumn<int>(
    'warn_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(7),
  );
  static const VerificationMeta _pillsPerDoseMeta = const VerificationMeta('pillsPerDose');
  @override
  late final GeneratedColumn<int> pillsPerDose = GeneratedColumn<int>(
    'pills_per_dose',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  @override
  late final GeneratedColumnWithTypeConverter<SupplementTiming, String> timing = GeneratedColumn<String>(
    'timing',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: Constant(SupplementTiming.any.name),
  ).withConverter<SupplementTiming>($SupplementsTable.$convertertiming);
  static const VerificationMeta _apartFromMeta = const VerificationMeta('apartFrom');
  @override
  late final GeneratedColumn<int> apartFrom = GeneratedColumn<int>(
    'apart_from',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _apartHoursMeta = const VerificationMeta('apartHours');
  @override
  late final GeneratedColumn<int> apartHours = GeneratedColumn<int>(
    'apart_hours',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(2),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    dose,
    minuteOfDay,
    weekdaysMask,
    active,
    stock,
    warnAt,
    pillsPerDose,
    timing,
    apartFrom,
    apartHours,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'supplements';
  @override
  VerificationContext validateIntegrity(Insertable<SupplementRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('dose')) {
      context.handle(_doseMeta, dose.isAcceptableOrUnknown(data['dose']!, _doseMeta));
    } else if (isInserting) {
      context.missing(_doseMeta);
    }
    if (data.containsKey('minute_of_day')) {
      context.handle(_minuteOfDayMeta, minuteOfDay.isAcceptableOrUnknown(data['minute_of_day']!, _minuteOfDayMeta));
    } else if (isInserting) {
      context.missing(_minuteOfDayMeta);
    }
    if (data.containsKey('weekdays_mask')) {
      context.handle(_weekdaysMaskMeta, weekdaysMask.isAcceptableOrUnknown(data['weekdays_mask']!, _weekdaysMaskMeta));
    } else if (isInserting) {
      context.missing(_weekdaysMaskMeta);
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    }
    if (data.containsKey('stock')) {
      context.handle(_stockMeta, stock.isAcceptableOrUnknown(data['stock']!, _stockMeta));
    }
    if (data.containsKey('warn_at')) {
      context.handle(_warnAtMeta, warnAt.isAcceptableOrUnknown(data['warn_at']!, _warnAtMeta));
    }
    if (data.containsKey('pills_per_dose')) {
      context.handle(_pillsPerDoseMeta, pillsPerDose.isAcceptableOrUnknown(data['pills_per_dose']!, _pillsPerDoseMeta));
    }
    if (data.containsKey('apart_from')) {
      context.handle(_apartFromMeta, apartFrom.isAcceptableOrUnknown(data['apart_from']!, _apartFromMeta));
    }
    if (data.containsKey('apart_hours')) {
      context.handle(_apartHoursMeta, apartHours.isAcceptableOrUnknown(data['apart_hours']!, _apartHoursMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SupplementRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SupplementRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      dose: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}dose'])!,
      minuteOfDay: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}minute_of_day'])!,
      weekdaysMask: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}weekdays_mask'])!,
      active: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}active'])!,
      stock: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}stock']),
      warnAt: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}warn_at'])!,
      pillsPerDose: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}pills_per_dose'])!,
      timing: $SupplementsTable.$convertertiming.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}timing'])!,
      ),
      apartFrom: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}apart_from']),
      apartHours: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}apart_hours'])!,
    );
  }

  @override
  $SupplementsTable createAlias(String alias) {
    return $SupplementsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SupplementTiming, String, String> $convertertiming =
      const EnumNameConverter<SupplementTiming>(SupplementTiming.values);
}

class SupplementRow extends DataClass implements Insertable<SupplementRow> {
  final int id;
  final String name;
  final String dose;
  final int minuteOfDay;
  final int weekdaysMask;
  final bool active;

  /// Pills left; null means stock is not tracked (v2).
  final int? stock;
  final int warnAt;
  final int pillsPerDose;

  /// v3: with food, empty stomach, or any time.
  final SupplementTiming timing;

  /// v3: keep this many hours apart from supplement [apartFrom].
  final int? apartFrom;
  final int apartHours;
  const SupplementRow({
    required this.id,
    required this.name,
    required this.dose,
    required this.minuteOfDay,
    required this.weekdaysMask,
    required this.active,
    this.stock,
    required this.warnAt,
    required this.pillsPerDose,
    required this.timing,
    this.apartFrom,
    required this.apartHours,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['dose'] = Variable<String>(dose);
    map['minute_of_day'] = Variable<int>(minuteOfDay);
    map['weekdays_mask'] = Variable<int>(weekdaysMask);
    map['active'] = Variable<bool>(active);
    if (!nullToAbsent || stock != null) {
      map['stock'] = Variable<int>(stock);
    }
    map['warn_at'] = Variable<int>(warnAt);
    map['pills_per_dose'] = Variable<int>(pillsPerDose);
    {
      map['timing'] = Variable<String>($SupplementsTable.$convertertiming.toSql(timing));
    }
    if (!nullToAbsent || apartFrom != null) {
      map['apart_from'] = Variable<int>(apartFrom);
    }
    map['apart_hours'] = Variable<int>(apartHours);
    return map;
  }

  SupplementsCompanion toCompanion(bool nullToAbsent) {
    return SupplementsCompanion(
      id: Value(id),
      name: Value(name),
      dose: Value(dose),
      minuteOfDay: Value(minuteOfDay),
      weekdaysMask: Value(weekdaysMask),
      active: Value(active),
      stock: stock == null && nullToAbsent ? const Value.absent() : Value(stock),
      warnAt: Value(warnAt),
      pillsPerDose: Value(pillsPerDose),
      timing: Value(timing),
      apartFrom: apartFrom == null && nullToAbsent ? const Value.absent() : Value(apartFrom),
      apartHours: Value(apartHours),
    );
  }

  factory SupplementRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SupplementRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      dose: serializer.fromJson<String>(json['dose']),
      minuteOfDay: serializer.fromJson<int>(json['minuteOfDay']),
      weekdaysMask: serializer.fromJson<int>(json['weekdaysMask']),
      active: serializer.fromJson<bool>(json['active']),
      stock: serializer.fromJson<int?>(json['stock']),
      warnAt: serializer.fromJson<int>(json['warnAt']),
      pillsPerDose: serializer.fromJson<int>(json['pillsPerDose']),
      timing: $SupplementsTable.$convertertiming.fromJson(serializer.fromJson<String>(json['timing'])),
      apartFrom: serializer.fromJson<int?>(json['apartFrom']),
      apartHours: serializer.fromJson<int>(json['apartHours']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'dose': serializer.toJson<String>(dose),
      'minuteOfDay': serializer.toJson<int>(minuteOfDay),
      'weekdaysMask': serializer.toJson<int>(weekdaysMask),
      'active': serializer.toJson<bool>(active),
      'stock': serializer.toJson<int?>(stock),
      'warnAt': serializer.toJson<int>(warnAt),
      'pillsPerDose': serializer.toJson<int>(pillsPerDose),
      'timing': serializer.toJson<String>($SupplementsTable.$convertertiming.toJson(timing)),
      'apartFrom': serializer.toJson<int?>(apartFrom),
      'apartHours': serializer.toJson<int>(apartHours),
    };
  }

  SupplementRow copyWith({
    int? id,
    String? name,
    String? dose,
    int? minuteOfDay,
    int? weekdaysMask,
    bool? active,
    Value<int?> stock = const Value.absent(),
    int? warnAt,
    int? pillsPerDose,
    SupplementTiming? timing,
    Value<int?> apartFrom = const Value.absent(),
    int? apartHours,
  }) => SupplementRow(
    id: id ?? this.id,
    name: name ?? this.name,
    dose: dose ?? this.dose,
    minuteOfDay: minuteOfDay ?? this.minuteOfDay,
    weekdaysMask: weekdaysMask ?? this.weekdaysMask,
    active: active ?? this.active,
    stock: stock.present ? stock.value : this.stock,
    warnAt: warnAt ?? this.warnAt,
    pillsPerDose: pillsPerDose ?? this.pillsPerDose,
    timing: timing ?? this.timing,
    apartFrom: apartFrom.present ? apartFrom.value : this.apartFrom,
    apartHours: apartHours ?? this.apartHours,
  );
  SupplementRow copyWithCompanion(SupplementsCompanion data) {
    return SupplementRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      dose: data.dose.present ? data.dose.value : this.dose,
      minuteOfDay: data.minuteOfDay.present ? data.minuteOfDay.value : this.minuteOfDay,
      weekdaysMask: data.weekdaysMask.present ? data.weekdaysMask.value : this.weekdaysMask,
      active: data.active.present ? data.active.value : this.active,
      stock: data.stock.present ? data.stock.value : this.stock,
      warnAt: data.warnAt.present ? data.warnAt.value : this.warnAt,
      pillsPerDose: data.pillsPerDose.present ? data.pillsPerDose.value : this.pillsPerDose,
      timing: data.timing.present ? data.timing.value : this.timing,
      apartFrom: data.apartFrom.present ? data.apartFrom.value : this.apartFrom,
      apartHours: data.apartHours.present ? data.apartHours.value : this.apartHours,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SupplementRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('dose: $dose, ')
          ..write('minuteOfDay: $minuteOfDay, ')
          ..write('weekdaysMask: $weekdaysMask, ')
          ..write('active: $active, ')
          ..write('stock: $stock, ')
          ..write('warnAt: $warnAt, ')
          ..write('pillsPerDose: $pillsPerDose, ')
          ..write('timing: $timing, ')
          ..write('apartFrom: $apartFrom, ')
          ..write('apartHours: $apartHours')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    dose,
    minuteOfDay,
    weekdaysMask,
    active,
    stock,
    warnAt,
    pillsPerDose,
    timing,
    apartFrom,
    apartHours,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SupplementRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.dose == this.dose &&
          other.minuteOfDay == this.minuteOfDay &&
          other.weekdaysMask == this.weekdaysMask &&
          other.active == this.active &&
          other.stock == this.stock &&
          other.warnAt == this.warnAt &&
          other.pillsPerDose == this.pillsPerDose &&
          other.timing == this.timing &&
          other.apartFrom == this.apartFrom &&
          other.apartHours == this.apartHours);
}

class SupplementsCompanion extends UpdateCompanion<SupplementRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> dose;
  final Value<int> minuteOfDay;
  final Value<int> weekdaysMask;
  final Value<bool> active;
  final Value<int?> stock;
  final Value<int> warnAt;
  final Value<int> pillsPerDose;
  final Value<SupplementTiming> timing;
  final Value<int?> apartFrom;
  final Value<int> apartHours;
  const SupplementsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.dose = const Value.absent(),
    this.minuteOfDay = const Value.absent(),
    this.weekdaysMask = const Value.absent(),
    this.active = const Value.absent(),
    this.stock = const Value.absent(),
    this.warnAt = const Value.absent(),
    this.pillsPerDose = const Value.absent(),
    this.timing = const Value.absent(),
    this.apartFrom = const Value.absent(),
    this.apartHours = const Value.absent(),
  });
  SupplementsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required String dose,
    required int minuteOfDay,
    required int weekdaysMask,
    this.active = const Value.absent(),
    this.stock = const Value.absent(),
    this.warnAt = const Value.absent(),
    this.pillsPerDose = const Value.absent(),
    this.timing = const Value.absent(),
    this.apartFrom = const Value.absent(),
    this.apartHours = const Value.absent(),
  }) : name = Value(name),
       dose = Value(dose),
       minuteOfDay = Value(minuteOfDay),
       weekdaysMask = Value(weekdaysMask);
  static Insertable<SupplementRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? dose,
    Expression<int>? minuteOfDay,
    Expression<int>? weekdaysMask,
    Expression<bool>? active,
    Expression<int>? stock,
    Expression<int>? warnAt,
    Expression<int>? pillsPerDose,
    Expression<String>? timing,
    Expression<int>? apartFrom,
    Expression<int>? apartHours,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (dose != null) 'dose': dose,
      if (minuteOfDay != null) 'minute_of_day': minuteOfDay,
      if (weekdaysMask != null) 'weekdays_mask': weekdaysMask,
      if (active != null) 'active': active,
      if (stock != null) 'stock': stock,
      if (warnAt != null) 'warn_at': warnAt,
      if (pillsPerDose != null) 'pills_per_dose': pillsPerDose,
      if (timing != null) 'timing': timing,
      if (apartFrom != null) 'apart_from': apartFrom,
      if (apartHours != null) 'apart_hours': apartHours,
    });
  }

  SupplementsCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<String>? dose,
    Value<int>? minuteOfDay,
    Value<int>? weekdaysMask,
    Value<bool>? active,
    Value<int?>? stock,
    Value<int>? warnAt,
    Value<int>? pillsPerDose,
    Value<SupplementTiming>? timing,
    Value<int?>? apartFrom,
    Value<int>? apartHours,
  }) {
    return SupplementsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      dose: dose ?? this.dose,
      minuteOfDay: minuteOfDay ?? this.minuteOfDay,
      weekdaysMask: weekdaysMask ?? this.weekdaysMask,
      active: active ?? this.active,
      stock: stock ?? this.stock,
      warnAt: warnAt ?? this.warnAt,
      pillsPerDose: pillsPerDose ?? this.pillsPerDose,
      timing: timing ?? this.timing,
      apartFrom: apartFrom ?? this.apartFrom,
      apartHours: apartHours ?? this.apartHours,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (dose.present) {
      map['dose'] = Variable<String>(dose.value);
    }
    if (minuteOfDay.present) {
      map['minute_of_day'] = Variable<int>(minuteOfDay.value);
    }
    if (weekdaysMask.present) {
      map['weekdays_mask'] = Variable<int>(weekdaysMask.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (stock.present) {
      map['stock'] = Variable<int>(stock.value);
    }
    if (warnAt.present) {
      map['warn_at'] = Variable<int>(warnAt.value);
    }
    if (pillsPerDose.present) {
      map['pills_per_dose'] = Variable<int>(pillsPerDose.value);
    }
    if (timing.present) {
      map['timing'] = Variable<String>($SupplementsTable.$convertertiming.toSql(timing.value));
    }
    if (apartFrom.present) {
      map['apart_from'] = Variable<int>(apartFrom.value);
    }
    if (apartHours.present) {
      map['apart_hours'] = Variable<int>(apartHours.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SupplementsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('dose: $dose, ')
          ..write('minuteOfDay: $minuteOfDay, ')
          ..write('weekdaysMask: $weekdaysMask, ')
          ..write('active: $active, ')
          ..write('stock: $stock, ')
          ..write('warnAt: $warnAt, ')
          ..write('pillsPerDose: $pillsPerDose, ')
          ..write('timing: $timing, ')
          ..write('apartFrom: $apartFrom, ')
          ..write('apartHours: $apartHours')
          ..write(')'))
        .toString();
  }
}

class $SupplementLogsTable extends SupplementLogs with TableInfo<$SupplementLogsTable, SupplementLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SupplementLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _supplementIdMeta = const VerificationMeta('supplementId');
  @override
  late final GeneratedColumn<int> supplementId = GeneratedColumn<int>(
    'supplement_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES supplements (id)'),
  );
  static const VerificationMeta _logicalDayMeta = const VerificationMeta('logicalDay');
  @override
  late final GeneratedColumn<int> logicalDay = GeneratedColumn<int>(
    'logical_day',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SupplementStatus, String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<SupplementStatus>($SupplementLogsTable.$converterstatus);
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, supplementId, logicalDay, status, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'supplement_logs';
  @override
  VerificationContext validateIntegrity(Insertable<SupplementLogRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('supplement_id')) {
      context.handle(_supplementIdMeta, supplementId.isAcceptableOrUnknown(data['supplement_id']!, _supplementIdMeta));
    } else if (isInserting) {
      context.missing(_supplementIdMeta);
    }
    if (data.containsKey('logical_day')) {
      context.handle(_logicalDayMeta, logicalDay.isAcceptableOrUnknown(data['logical_day']!, _logicalDayMeta));
    } else if (isInserting) {
      context.missing(_logicalDayMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SupplementLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SupplementLogRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      supplementId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}supplement_id'])!,
      logicalDay: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}logical_day'])!,
      status: $SupplementLogsTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      ),
      at: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}at'])!,
    );
  }

  @override
  $SupplementLogsTable createAlias(String alias) {
    return $SupplementLogsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SupplementStatus, String, String> $converterstatus =
      const EnumNameConverter<SupplementStatus>(SupplementStatus.values);
}

class SupplementLogRow extends DataClass implements Insertable<SupplementLogRow> {
  final int id;
  final int supplementId;

  /// [dayKey] of the logical day (yyyymmdd), stable across timezone changes.
  final int logicalDay;
  final SupplementStatus status;
  final DateTime at;
  const SupplementLogRow({
    required this.id,
    required this.supplementId,
    required this.logicalDay,
    required this.status,
    required this.at,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['supplement_id'] = Variable<int>(supplementId);
    map['logical_day'] = Variable<int>(logicalDay);
    {
      map['status'] = Variable<String>($SupplementLogsTable.$converterstatus.toSql(status));
    }
    map['at'] = Variable<DateTime>(at);
    return map;
  }

  SupplementLogsCompanion toCompanion(bool nullToAbsent) {
    return SupplementLogsCompanion(
      id: Value(id),
      supplementId: Value(supplementId),
      logicalDay: Value(logicalDay),
      status: Value(status),
      at: Value(at),
    );
  }

  factory SupplementLogRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SupplementLogRow(
      id: serializer.fromJson<int>(json['id']),
      supplementId: serializer.fromJson<int>(json['supplementId']),
      logicalDay: serializer.fromJson<int>(json['logicalDay']),
      status: $SupplementLogsTable.$converterstatus.fromJson(serializer.fromJson<String>(json['status'])),
      at: serializer.fromJson<DateTime>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'supplementId': serializer.toJson<int>(supplementId),
      'logicalDay': serializer.toJson<int>(logicalDay),
      'status': serializer.toJson<String>($SupplementLogsTable.$converterstatus.toJson(status)),
      'at': serializer.toJson<DateTime>(at),
    };
  }

  SupplementLogRow copyWith({int? id, int? supplementId, int? logicalDay, SupplementStatus? status, DateTime? at}) =>
      SupplementLogRow(
        id: id ?? this.id,
        supplementId: supplementId ?? this.supplementId,
        logicalDay: logicalDay ?? this.logicalDay,
        status: status ?? this.status,
        at: at ?? this.at,
      );
  SupplementLogRow copyWithCompanion(SupplementLogsCompanion data) {
    return SupplementLogRow(
      id: data.id.present ? data.id.value : this.id,
      supplementId: data.supplementId.present ? data.supplementId.value : this.supplementId,
      logicalDay: data.logicalDay.present ? data.logicalDay.value : this.logicalDay,
      status: data.status.present ? data.status.value : this.status,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SupplementLogRow(')
          ..write('id: $id, ')
          ..write('supplementId: $supplementId, ')
          ..write('logicalDay: $logicalDay, ')
          ..write('status: $status, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, supplementId, logicalDay, status, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SupplementLogRow &&
          other.id == this.id &&
          other.supplementId == this.supplementId &&
          other.logicalDay == this.logicalDay &&
          other.status == this.status &&
          other.at == this.at);
}

class SupplementLogsCompanion extends UpdateCompanion<SupplementLogRow> {
  final Value<int> id;
  final Value<int> supplementId;
  final Value<int> logicalDay;
  final Value<SupplementStatus> status;
  final Value<DateTime> at;
  const SupplementLogsCompanion({
    this.id = const Value.absent(),
    this.supplementId = const Value.absent(),
    this.logicalDay = const Value.absent(),
    this.status = const Value.absent(),
    this.at = const Value.absent(),
  });
  SupplementLogsCompanion.insert({
    this.id = const Value.absent(),
    required int supplementId,
    required int logicalDay,
    required SupplementStatus status,
    required DateTime at,
  }) : supplementId = Value(supplementId),
       logicalDay = Value(logicalDay),
       status = Value(status),
       at = Value(at);
  static Insertable<SupplementLogRow> custom({
    Expression<int>? id,
    Expression<int>? supplementId,
    Expression<int>? logicalDay,
    Expression<String>? status,
    Expression<DateTime>? at,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (supplementId != null) 'supplement_id': supplementId,
      if (logicalDay != null) 'logical_day': logicalDay,
      if (status != null) 'status': status,
      if (at != null) 'at': at,
    });
  }

  SupplementLogsCompanion copyWith({
    Value<int>? id,
    Value<int>? supplementId,
    Value<int>? logicalDay,
    Value<SupplementStatus>? status,
    Value<DateTime>? at,
  }) {
    return SupplementLogsCompanion(
      id: id ?? this.id,
      supplementId: supplementId ?? this.supplementId,
      logicalDay: logicalDay ?? this.logicalDay,
      status: status ?? this.status,
      at: at ?? this.at,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (supplementId.present) {
      map['supplement_id'] = Variable<int>(supplementId.value);
    }
    if (logicalDay.present) {
      map['logical_day'] = Variable<int>(logicalDay.value);
    }
    if (status.present) {
      map['status'] = Variable<String>($SupplementLogsTable.$converterstatus.toSql(status.value));
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SupplementLogsCompanion(')
          ..write('id: $id, ')
          ..write('supplementId: $supplementId, ')
          ..write('logicalDay: $logicalDay, ')
          ..write('status: $status, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }
}

class $NotificationLogsTable extends NotificationLogs with TableInfo<$NotificationLogsTable, NotificationLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NotificationLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  @override
  late final GeneratedColumnWithTypeConverter<NotificationKind, String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<NotificationKind>($NotificationLogsTable.$converterkind);
  static const VerificationMeta _refIdMeta = const VerificationMeta('refId');
  @override
  late final GeneratedColumn<int> refId = GeneratedColumn<int>(
    'ref_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scheduledAtMeta = const VerificationMeta('scheduledAt');
  @override
  late final GeneratedColumn<DateTime> scheduledAt = GeneratedColumn<DateTime>(
    'scheduled_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answeredAtMeta = const VerificationMeta('answeredAt');
  @override
  late final GeneratedColumn<DateTime> answeredAt = GeneratedColumn<DateTime>(
    'answered_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nudgedMeta = const VerificationMeta('nudged');
  @override
  late final GeneratedColumn<bool> nudged = GeneratedColumn<bool>(
    'nudged',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("nudged" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, kind, refId, scheduledAt, answeredAt, nudged];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'notification_logs';
  @override
  VerificationContext validateIntegrity(Insertable<NotificationLogRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('ref_id')) {
      context.handle(_refIdMeta, refId.isAcceptableOrUnknown(data['ref_id']!, _refIdMeta));
    }
    if (data.containsKey('scheduled_at')) {
      context.handle(_scheduledAtMeta, scheduledAt.isAcceptableOrUnknown(data['scheduled_at']!, _scheduledAtMeta));
    } else if (isInserting) {
      context.missing(_scheduledAtMeta);
    }
    if (data.containsKey('answered_at')) {
      context.handle(_answeredAtMeta, answeredAt.isAcceptableOrUnknown(data['answered_at']!, _answeredAtMeta));
    }
    if (data.containsKey('nudged')) {
      context.handle(_nudgedMeta, nudged.isAcceptableOrUnknown(data['nudged']!, _nudgedMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  NotificationLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NotificationLogRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      kind: $NotificationLogsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ),
      refId: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}ref_id']),
      scheduledAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}scheduled_at'])!,
      answeredAt: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}answered_at']),
      nudged: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}nudged'])!,
    );
  }

  @override
  $NotificationLogsTable createAlias(String alias) {
    return $NotificationLogsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<NotificationKind, String, String> $converterkind =
      const EnumNameConverter<NotificationKind>(NotificationKind.values);
}

class NotificationLogRow extends DataClass implements Insertable<NotificationLogRow> {
  final int id;
  final NotificationKind kind;
  final int? refId;
  final DateTime scheduledAt;
  final DateTime? answeredAt;
  final bool nudged;
  const NotificationLogRow({
    required this.id,
    required this.kind,
    this.refId,
    required this.scheduledAt,
    this.answeredAt,
    required this.nudged,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    {
      map['kind'] = Variable<String>($NotificationLogsTable.$converterkind.toSql(kind));
    }
    if (!nullToAbsent || refId != null) {
      map['ref_id'] = Variable<int>(refId);
    }
    map['scheduled_at'] = Variable<DateTime>(scheduledAt);
    if (!nullToAbsent || answeredAt != null) {
      map['answered_at'] = Variable<DateTime>(answeredAt);
    }
    map['nudged'] = Variable<bool>(nudged);
    return map;
  }

  NotificationLogsCompanion toCompanion(bool nullToAbsent) {
    return NotificationLogsCompanion(
      id: Value(id),
      kind: Value(kind),
      refId: refId == null && nullToAbsent ? const Value.absent() : Value(refId),
      scheduledAt: Value(scheduledAt),
      answeredAt: answeredAt == null && nullToAbsent ? const Value.absent() : Value(answeredAt),
      nudged: Value(nudged),
    );
  }

  factory NotificationLogRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NotificationLogRow(
      id: serializer.fromJson<int>(json['id']),
      kind: $NotificationLogsTable.$converterkind.fromJson(serializer.fromJson<String>(json['kind'])),
      refId: serializer.fromJson<int?>(json['refId']),
      scheduledAt: serializer.fromJson<DateTime>(json['scheduledAt']),
      answeredAt: serializer.fromJson<DateTime?>(json['answeredAt']),
      nudged: serializer.fromJson<bool>(json['nudged']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>($NotificationLogsTable.$converterkind.toJson(kind)),
      'refId': serializer.toJson<int?>(refId),
      'scheduledAt': serializer.toJson<DateTime>(scheduledAt),
      'answeredAt': serializer.toJson<DateTime?>(answeredAt),
      'nudged': serializer.toJson<bool>(nudged),
    };
  }

  NotificationLogRow copyWith({
    int? id,
    NotificationKind? kind,
    Value<int?> refId = const Value.absent(),
    DateTime? scheduledAt,
    Value<DateTime?> answeredAt = const Value.absent(),
    bool? nudged,
  }) => NotificationLogRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    refId: refId.present ? refId.value : this.refId,
    scheduledAt: scheduledAt ?? this.scheduledAt,
    answeredAt: answeredAt.present ? answeredAt.value : this.answeredAt,
    nudged: nudged ?? this.nudged,
  );
  NotificationLogRow copyWithCompanion(NotificationLogsCompanion data) {
    return NotificationLogRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      refId: data.refId.present ? data.refId.value : this.refId,
      scheduledAt: data.scheduledAt.present ? data.scheduledAt.value : this.scheduledAt,
      answeredAt: data.answeredAt.present ? data.answeredAt.value : this.answeredAt,
      nudged: data.nudged.present ? data.nudged.value : this.nudged,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NotificationLogRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('refId: $refId, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('nudged: $nudged')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, refId, scheduledAt, answeredAt, nudged);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NotificationLogRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.refId == this.refId &&
          other.scheduledAt == this.scheduledAt &&
          other.answeredAt == this.answeredAt &&
          other.nudged == this.nudged);
}

class NotificationLogsCompanion extends UpdateCompanion<NotificationLogRow> {
  final Value<int> id;
  final Value<NotificationKind> kind;
  final Value<int?> refId;
  final Value<DateTime> scheduledAt;
  final Value<DateTime?> answeredAt;
  final Value<bool> nudged;
  const NotificationLogsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.refId = const Value.absent(),
    this.scheduledAt = const Value.absent(),
    this.answeredAt = const Value.absent(),
    this.nudged = const Value.absent(),
  });
  NotificationLogsCompanion.insert({
    this.id = const Value.absent(),
    required NotificationKind kind,
    this.refId = const Value.absent(),
    required DateTime scheduledAt,
    this.answeredAt = const Value.absent(),
    this.nudged = const Value.absent(),
  }) : kind = Value(kind),
       scheduledAt = Value(scheduledAt);
  static Insertable<NotificationLogRow> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<int>? refId,
    Expression<DateTime>? scheduledAt,
    Expression<DateTime>? answeredAt,
    Expression<bool>? nudged,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (refId != null) 'ref_id': refId,
      if (scheduledAt != null) 'scheduled_at': scheduledAt,
      if (answeredAt != null) 'answered_at': answeredAt,
      if (nudged != null) 'nudged': nudged,
    });
  }

  NotificationLogsCompanion copyWith({
    Value<int>? id,
    Value<NotificationKind>? kind,
    Value<int?>? refId,
    Value<DateTime>? scheduledAt,
    Value<DateTime?>? answeredAt,
    Value<bool>? nudged,
  }) {
    return NotificationLogsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      refId: refId ?? this.refId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      answeredAt: answeredAt ?? this.answeredAt,
      nudged: nudged ?? this.nudged,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>($NotificationLogsTable.$converterkind.toSql(kind.value));
    }
    if (refId.present) {
      map['ref_id'] = Variable<int>(refId.value);
    }
    if (scheduledAt.present) {
      map['scheduled_at'] = Variable<DateTime>(scheduledAt.value);
    }
    if (answeredAt.present) {
      map['answered_at'] = Variable<DateTime>(answeredAt.value);
    }
    if (nudged.present) {
      map['nudged'] = Variable<bool>(nudged.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NotificationLogsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('refId: $refId, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('nudged: $nudged')
          ..write(')'))
        .toString();
  }
}

class $BottlesTable extends Bottles with TableInfo<$BottlesTable, BottleRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $BottlesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _mlMeta = const VerificationMeta('ml');
  @override
  late final GeneratedColumn<int> ml = GeneratedColumn<int>(
    'ml',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
    'active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortMeta = const VerificationMeta('sort');
  @override
  late final GeneratedColumn<int> sort = GeneratedColumn<int>(
    'sort',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [id, name, ml, active, sort];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'bottles';
  @override
  VerificationContext validateIntegrity(Insertable<BottleRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('ml')) {
      context.handle(_mlMeta, ml.isAcceptableOrUnknown(data['ml']!, _mlMeta));
    } else if (isInserting) {
      context.missing(_mlMeta);
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta, active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    }
    if (data.containsKey('sort')) {
      context.handle(_sortMeta, sort.isAcceptableOrUnknown(data['sort']!, _sortMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  BottleRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return BottleRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      ml: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}ml'])!,
      active: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}active'])!,
      sort: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}sort'])!,
    );
  }

  @override
  $BottlesTable createAlias(String alias) {
    return $BottlesTable(attachedDatabase, alias);
  }
}

class BottleRow extends DataClass implements Insertable<BottleRow> {
  final int id;
  final String name;
  final int ml;
  final bool active;
  final int sort;
  const BottleRow({required this.id, required this.name, required this.ml, required this.active, required this.sort});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['ml'] = Variable<int>(ml);
    map['active'] = Variable<bool>(active);
    map['sort'] = Variable<int>(sort);
    return map;
  }

  BottlesCompanion toCompanion(bool nullToAbsent) {
    return BottlesCompanion(id: Value(id), name: Value(name), ml: Value(ml), active: Value(active), sort: Value(sort));
  }

  factory BottleRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return BottleRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      ml: serializer.fromJson<int>(json['ml']),
      active: serializer.fromJson<bool>(json['active']),
      sort: serializer.fromJson<int>(json['sort']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'ml': serializer.toJson<int>(ml),
      'active': serializer.toJson<bool>(active),
      'sort': serializer.toJson<int>(sort),
    };
  }

  BottleRow copyWith({int? id, String? name, int? ml, bool? active, int? sort}) => BottleRow(
    id: id ?? this.id,
    name: name ?? this.name,
    ml: ml ?? this.ml,
    active: active ?? this.active,
    sort: sort ?? this.sort,
  );
  BottleRow copyWithCompanion(BottlesCompanion data) {
    return BottleRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      ml: data.ml.present ? data.ml.value : this.ml,
      active: data.active.present ? data.active.value : this.active,
      sort: data.sort.present ? data.sort.value : this.sort,
    );
  }

  @override
  String toString() {
    return (StringBuffer('BottleRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('ml: $ml, ')
          ..write('active: $active, ')
          ..write('sort: $sort')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, ml, active, sort);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is BottleRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.ml == this.ml &&
          other.active == this.active &&
          other.sort == this.sort);
}

class BottlesCompanion extends UpdateCompanion<BottleRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<int> ml;
  final Value<bool> active;
  final Value<int> sort;
  const BottlesCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.ml = const Value.absent(),
    this.active = const Value.absent(),
    this.sort = const Value.absent(),
  });
  BottlesCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    required int ml,
    this.active = const Value.absent(),
    this.sort = const Value.absent(),
  }) : name = Value(name),
       ml = Value(ml);
  static Insertable<BottleRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<int>? ml,
    Expression<bool>? active,
    Expression<int>? sort,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (ml != null) 'ml': ml,
      if (active != null) 'active': active,
      if (sort != null) 'sort': sort,
    });
  }

  BottlesCompanion copyWith({
    Value<int>? id,
    Value<String>? name,
    Value<int>? ml,
    Value<bool>? active,
    Value<int>? sort,
  }) {
    return BottlesCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      ml: ml ?? this.ml,
      active: active ?? this.active,
      sort: sort ?? this.sort,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (ml.present) {
      map['ml'] = Variable<int>(ml.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (sort.present) {
      map['sort'] = Variable<int>(sort.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('BottlesCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('ml: $ml, ')
          ..write('active: $active, ')
          ..write('sort: $sort')
          ..write(')'))
        .toString();
  }
}

class $ReminderEventsTable extends ReminderEvents with TableInfo<$ReminderEventsTable, ReminderEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ReminderEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _dayKeyMeta = const VerificationMeta('dayKey');
  @override
  late final GeneratedColumn<int> dayKey = GeneratedColumn<int>(
    'day_key',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<DateTime> at = GeneratedColumn<DateTime>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _shownMeta = const VerificationMeta('shown');
  @override
  late final GeneratedColumn<bool> shown = GeneratedColumn<bool>(
    'shown',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("shown" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [id, dayKey, at, shown];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'reminder_events';
  @override
  VerificationContext validateIntegrity(Insertable<ReminderEventRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('day_key')) {
      context.handle(_dayKeyMeta, dayKey.isAcceptableOrUnknown(data['day_key']!, _dayKeyMeta));
    } else if (isInserting) {
      context.missing(_dayKeyMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('shown')) {
      context.handle(_shownMeta, shown.isAcceptableOrUnknown(data['shown']!, _shownMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ReminderEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ReminderEventRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      dayKey: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}day_key'])!,
      at: attachedDatabase.typeMapping.read(DriftSqlType.dateTime, data['${effectivePrefix}at'])!,
      shown: attachedDatabase.typeMapping.read(DriftSqlType.bool, data['${effectivePrefix}shown'])!,
    );
  }

  @override
  $ReminderEventsTable createAlias(String alias) {
    return $ReminderEventsTable(attachedDatabase, alias);
  }
}

class ReminderEventRow extends DataClass implements Insertable<ReminderEventRow> {
  final int id;
  final int dayKey;
  final DateTime at;
  final bool shown;
  const ReminderEventRow({required this.id, required this.dayKey, required this.at, required this.shown});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['day_key'] = Variable<int>(dayKey);
    map['at'] = Variable<DateTime>(at);
    map['shown'] = Variable<bool>(shown);
    return map;
  }

  ReminderEventsCompanion toCompanion(bool nullToAbsent) {
    return ReminderEventsCompanion(id: Value(id), dayKey: Value(dayKey), at: Value(at), shown: Value(shown));
  }

  factory ReminderEventRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ReminderEventRow(
      id: serializer.fromJson<int>(json['id']),
      dayKey: serializer.fromJson<int>(json['dayKey']),
      at: serializer.fromJson<DateTime>(json['at']),
      shown: serializer.fromJson<bool>(json['shown']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'dayKey': serializer.toJson<int>(dayKey),
      'at': serializer.toJson<DateTime>(at),
      'shown': serializer.toJson<bool>(shown),
    };
  }

  ReminderEventRow copyWith({int? id, int? dayKey, DateTime? at, bool? shown}) =>
      ReminderEventRow(id: id ?? this.id, dayKey: dayKey ?? this.dayKey, at: at ?? this.at, shown: shown ?? this.shown);
  ReminderEventRow copyWithCompanion(ReminderEventsCompanion data) {
    return ReminderEventRow(
      id: data.id.present ? data.id.value : this.id,
      dayKey: data.dayKey.present ? data.dayKey.value : this.dayKey,
      at: data.at.present ? data.at.value : this.at,
      shown: data.shown.present ? data.shown.value : this.shown,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ReminderEventRow(')
          ..write('id: $id, ')
          ..write('dayKey: $dayKey, ')
          ..write('at: $at, ')
          ..write('shown: $shown')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, dayKey, at, shown);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ReminderEventRow &&
          other.id == this.id &&
          other.dayKey == this.dayKey &&
          other.at == this.at &&
          other.shown == this.shown);
}

class ReminderEventsCompanion extends UpdateCompanion<ReminderEventRow> {
  final Value<int> id;
  final Value<int> dayKey;
  final Value<DateTime> at;
  final Value<bool> shown;
  const ReminderEventsCompanion({
    this.id = const Value.absent(),
    this.dayKey = const Value.absent(),
    this.at = const Value.absent(),
    this.shown = const Value.absent(),
  });
  ReminderEventsCompanion.insert({
    this.id = const Value.absent(),
    required int dayKey,
    required DateTime at,
    this.shown = const Value.absent(),
  }) : dayKey = Value(dayKey),
       at = Value(at);
  static Insertable<ReminderEventRow> custom({
    Expression<int>? id,
    Expression<int>? dayKey,
    Expression<DateTime>? at,
    Expression<bool>? shown,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (dayKey != null) 'day_key': dayKey,
      if (at != null) 'at': at,
      if (shown != null) 'shown': shown,
    });
  }

  ReminderEventsCompanion copyWith({Value<int>? id, Value<int>? dayKey, Value<DateTime>? at, Value<bool>? shown}) {
    return ReminderEventsCompanion(
      id: id ?? this.id,
      dayKey: dayKey ?? this.dayKey,
      at: at ?? this.at,
      shown: shown ?? this.shown,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (dayKey.present) {
      map['day_key'] = Variable<int>(dayKey.value);
    }
    if (at.present) {
      map['at'] = Variable<DateTime>(at.value);
    }
    if (shown.present) {
      map['shown'] = Variable<bool>(shown.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ReminderEventsCompanion(')
          ..write('id: $id, ')
          ..write('dayKey: $dayKey, ')
          ..write('at: $at, ')
          ..write('shown: $shown')
          ..write(')'))
        .toString();
  }
}

abstract class _$RefillDatabase extends GeneratedDatabase {
  _$RefillDatabase(QueryExecutor e) : super(e);
  $RefillDatabaseManager get managers => $RefillDatabaseManager(this);
  late final $SettingsTableTable settingsTable = $SettingsTableTable(this);
  late final $IntakeEntriesTable intakeEntries = $IntakeEntriesTable(this);
  late final $SupplementsTable supplements = $SupplementsTable(this);
  late final $SupplementLogsTable supplementLogs = $SupplementLogsTable(this);
  late final $NotificationLogsTable notificationLogs = $NotificationLogsTable(this);
  late final $BottlesTable bottles = $BottlesTable(this);
  late final $ReminderEventsTable reminderEvents = $ReminderEventsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    settingsTable,
    intakeEntries,
    supplements,
    supplementLogs,
    notificationLogs,
    bottles,
    reminderEvents,
  ];
}

typedef $$SettingsTableTableCreateCompanionBuilder =
    SettingsTableCompanion Function({
      Value<int> id,
      required int bottleMl,
      required int goalMl,
      required int wakeMinute,
      required int sleepMinute,
      Value<int> snoozeMinutes,
      Value<int?> weightKg,
      Value<String> unit,
      Value<bool> remindersEnabled,
      Value<DateTime?> quietUntil,
      Value<bool> onlyWhenBehind,
      Value<int?> reminderBudget,
      Value<bool> healthSync,
      Value<int> healthSyncedId,
      Value<int> markHeightCm,
    });
typedef $$SettingsTableTableUpdateCompanionBuilder =
    SettingsTableCompanion Function({
      Value<int> id,
      Value<int> bottleMl,
      Value<int> goalMl,
      Value<int> wakeMinute,
      Value<int> sleepMinute,
      Value<int> snoozeMinutes,
      Value<int?> weightKg,
      Value<String> unit,
      Value<bool> remindersEnabled,
      Value<DateTime?> quietUntil,
      Value<bool> onlyWhenBehind,
      Value<int?> reminderBudget,
      Value<bool> healthSync,
      Value<int> healthSyncedId,
      Value<int> markHeightCm,
    });

class $$SettingsTableTableFilterComposer extends Composer<_$RefillDatabase, $SettingsTableTable> {
  $$SettingsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get bottleMl =>
      $composableBuilder(column: $table.bottleMl, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get goalMl =>
      $composableBuilder(column: $table.goalMl, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get wakeMinute =>
      $composableBuilder(column: $table.wakeMinute, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sleepMinute =>
      $composableBuilder(column: $table.sleepMinute, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get snoozeMinutes =>
      $composableBuilder(column: $table.snoozeMinutes, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get unit => $composableBuilder(column: $table.unit, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get remindersEnabled =>
      $composableBuilder(column: $table.remindersEnabled, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get quietUntil =>
      $composableBuilder(column: $table.quietUntil, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get onlyWhenBehind =>
      $composableBuilder(column: $table.onlyWhenBehind, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get reminderBudget =>
      $composableBuilder(column: $table.reminderBudget, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get healthSync =>
      $composableBuilder(column: $table.healthSync, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get healthSyncedId =>
      $composableBuilder(column: $table.healthSyncedId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get markHeightCm =>
      $composableBuilder(column: $table.markHeightCm, builder: (column) => ColumnFilters(column));
}

class $$SettingsTableTableOrderingComposer extends Composer<_$RefillDatabase, $SettingsTableTable> {
  $$SettingsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get bottleMl =>
      $composableBuilder(column: $table.bottleMl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get goalMl =>
      $composableBuilder(column: $table.goalMl, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get wakeMinute =>
      $composableBuilder(column: $table.wakeMinute, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sleepMinute =>
      $composableBuilder(column: $table.sleepMinute, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get snoozeMinutes =>
      $composableBuilder(column: $table.snoozeMinutes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get weightKg =>
      $composableBuilder(column: $table.weightKg, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get remindersEnabled =>
      $composableBuilder(column: $table.remindersEnabled, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get quietUntil =>
      $composableBuilder(column: $table.quietUntil, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get onlyWhenBehind =>
      $composableBuilder(column: $table.onlyWhenBehind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get reminderBudget =>
      $composableBuilder(column: $table.reminderBudget, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get healthSync =>
      $composableBuilder(column: $table.healthSync, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get healthSyncedId =>
      $composableBuilder(column: $table.healthSyncedId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get markHeightCm =>
      $composableBuilder(column: $table.markHeightCm, builder: (column) => ColumnOrderings(column));
}

class $$SettingsTableTableAnnotationComposer extends Composer<_$RefillDatabase, $SettingsTableTable> {
  $$SettingsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get bottleMl => $composableBuilder(column: $table.bottleMl, builder: (column) => column);

  GeneratedColumn<int> get goalMl => $composableBuilder(column: $table.goalMl, builder: (column) => column);

  GeneratedColumn<int> get wakeMinute => $composableBuilder(column: $table.wakeMinute, builder: (column) => column);

  GeneratedColumn<int> get sleepMinute => $composableBuilder(column: $table.sleepMinute, builder: (column) => column);

  GeneratedColumn<int> get snoozeMinutes =>
      $composableBuilder(column: $table.snoozeMinutes, builder: (column) => column);

  GeneratedColumn<int> get weightKg => $composableBuilder(column: $table.weightKg, builder: (column) => column);

  GeneratedColumn<String> get unit => $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<bool> get remindersEnabled =>
      $composableBuilder(column: $table.remindersEnabled, builder: (column) => column);

  GeneratedColumn<DateTime> get quietUntil =>
      $composableBuilder(column: $table.quietUntil, builder: (column) => column);

  GeneratedColumn<bool> get onlyWhenBehind =>
      $composableBuilder(column: $table.onlyWhenBehind, builder: (column) => column);

  GeneratedColumn<int> get reminderBudget =>
      $composableBuilder(column: $table.reminderBudget, builder: (column) => column);

  GeneratedColumn<bool> get healthSync => $composableBuilder(column: $table.healthSync, builder: (column) => column);

  GeneratedColumn<int> get healthSyncedId =>
      $composableBuilder(column: $table.healthSyncedId, builder: (column) => column);

  GeneratedColumn<int> get markHeightCm => $composableBuilder(column: $table.markHeightCm, builder: (column) => column);
}

class $$SettingsTableTableTableManager
    extends
        RootTableManager<
          _$RefillDatabase,
          $SettingsTableTable,
          SettingsRow,
          $$SettingsTableTableFilterComposer,
          $$SettingsTableTableOrderingComposer,
          $$SettingsTableTableAnnotationComposer,
          $$SettingsTableTableCreateCompanionBuilder,
          $$SettingsTableTableUpdateCompanionBuilder,
          (SettingsRow, BaseReferences<_$RefillDatabase, $SettingsTableTable, SettingsRow>),
          SettingsRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableTableManager(_$RefillDatabase db, $SettingsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SettingsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SettingsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SettingsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> bottleMl = const Value.absent(),
                Value<int> goalMl = const Value.absent(),
                Value<int> wakeMinute = const Value.absent(),
                Value<int> sleepMinute = const Value.absent(),
                Value<int> snoozeMinutes = const Value.absent(),
                Value<int?> weightKg = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<bool> remindersEnabled = const Value.absent(),
                Value<DateTime?> quietUntil = const Value.absent(),
                Value<bool> onlyWhenBehind = const Value.absent(),
                Value<int?> reminderBudget = const Value.absent(),
                Value<bool> healthSync = const Value.absent(),
                Value<int> healthSyncedId = const Value.absent(),
                Value<int> markHeightCm = const Value.absent(),
              }) => SettingsTableCompanion(
                id: id,
                bottleMl: bottleMl,
                goalMl: goalMl,
                wakeMinute: wakeMinute,
                sleepMinute: sleepMinute,
                snoozeMinutes: snoozeMinutes,
                weightKg: weightKg,
                unit: unit,
                remindersEnabled: remindersEnabled,
                quietUntil: quietUntil,
                onlyWhenBehind: onlyWhenBehind,
                reminderBudget: reminderBudget,
                healthSync: healthSync,
                healthSyncedId: healthSyncedId,
                markHeightCm: markHeightCm,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int bottleMl,
                required int goalMl,
                required int wakeMinute,
                required int sleepMinute,
                Value<int> snoozeMinutes = const Value.absent(),
                Value<int?> weightKg = const Value.absent(),
                Value<String> unit = const Value.absent(),
                Value<bool> remindersEnabled = const Value.absent(),
                Value<DateTime?> quietUntil = const Value.absent(),
                Value<bool> onlyWhenBehind = const Value.absent(),
                Value<int?> reminderBudget = const Value.absent(),
                Value<bool> healthSync = const Value.absent(),
                Value<int> healthSyncedId = const Value.absent(),
                Value<int> markHeightCm = const Value.absent(),
              }) => SettingsTableCompanion.insert(
                id: id,
                bottleMl: bottleMl,
                goalMl: goalMl,
                wakeMinute: wakeMinute,
                sleepMinute: sleepMinute,
                snoozeMinutes: snoozeMinutes,
                weightKg: weightKg,
                unit: unit,
                remindersEnabled: remindersEnabled,
                quietUntil: quietUntil,
                onlyWhenBehind: onlyWhenBehind,
                reminderBudget: reminderBudget,
                healthSync: healthSync,
                healthSyncedId: healthSyncedId,
                markHeightCm: markHeightCm,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTableTable, SettingsRow>(table),
                  BaseReferences<_$RefillDatabase, $SettingsTableTable, SettingsRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$RefillDatabase,
      $SettingsTableTable,
      SettingsRow,
      $$SettingsTableTableFilterComposer,
      $$SettingsTableTableOrderingComposer,
      $$SettingsTableTableAnnotationComposer,
      $$SettingsTableTableCreateCompanionBuilder,
      $$SettingsTableTableUpdateCompanionBuilder,
      (SettingsRow, BaseReferences<_$RefillDatabase, $SettingsTableTable, SettingsRow>),
      SettingsRow,
      PrefetchHooks Function()
    >;
typedef $$IntakeEntriesTableCreateCompanionBuilder =
    IntakeEntriesCompanion Function({
      Value<int> id,
      required int logicalDay,
      required DateTime at,
      required int ml,
      required IntakeSource source,
      Value<double?> bottleLevelAfter,
    });
typedef $$IntakeEntriesTableUpdateCompanionBuilder =
    IntakeEntriesCompanion Function({
      Value<int> id,
      Value<int> logicalDay,
      Value<DateTime> at,
      Value<int> ml,
      Value<IntakeSource> source,
      Value<double?> bottleLevelAfter,
    });

class $$IntakeEntriesTableFilterComposer extends Composer<_$RefillDatabase, $IntakeEntriesTable> {
  $$IntakeEntriesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get logicalDay =>
      $composableBuilder(column: $table.logicalDay, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get ml => $composableBuilder(column: $table.ml, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<IntakeSource, IntakeSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<double> get bottleLevelAfter =>
      $composableBuilder(column: $table.bottleLevelAfter, builder: (column) => ColumnFilters(column));
}

class $$IntakeEntriesTableOrderingComposer extends Composer<_$RefillDatabase, $IntakeEntriesTable> {
  $$IntakeEntriesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get logicalDay =>
      $composableBuilder(column: $table.logicalDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get ml => $composableBuilder(column: $table.ml, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get bottleLevelAfter =>
      $composableBuilder(column: $table.bottleLevelAfter, builder: (column) => ColumnOrderings(column));
}

class $$IntakeEntriesTableAnnotationComposer extends Composer<_$RefillDatabase, $IntakeEntriesTable> {
  $$IntakeEntriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get logicalDay => $composableBuilder(column: $table.logicalDay, builder: (column) => column);

  GeneratedColumn<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<int> get ml => $composableBuilder(column: $table.ml, builder: (column) => column);

  GeneratedColumnWithTypeConverter<IntakeSource, String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<double> get bottleLevelAfter =>
      $composableBuilder(column: $table.bottleLevelAfter, builder: (column) => column);
}

class $$IntakeEntriesTableTableManager
    extends
        RootTableManager<
          _$RefillDatabase,
          $IntakeEntriesTable,
          IntakeRow,
          $$IntakeEntriesTableFilterComposer,
          $$IntakeEntriesTableOrderingComposer,
          $$IntakeEntriesTableAnnotationComposer,
          $$IntakeEntriesTableCreateCompanionBuilder,
          $$IntakeEntriesTableUpdateCompanionBuilder,
          (IntakeRow, BaseReferences<_$RefillDatabase, $IntakeEntriesTable, IntakeRow>),
          IntakeRow,
          PrefetchHooks Function()
        > {
  $$IntakeEntriesTableTableManager(_$RefillDatabase db, $IntakeEntriesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$IntakeEntriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$IntakeEntriesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$IntakeEntriesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> logicalDay = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<int> ml = const Value.absent(),
                Value<IntakeSource> source = const Value.absent(),
                Value<double?> bottleLevelAfter = const Value.absent(),
              }) => IntakeEntriesCompanion(
                id: id,
                logicalDay: logicalDay,
                at: at,
                ml: ml,
                source: source,
                bottleLevelAfter: bottleLevelAfter,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int logicalDay,
                required DateTime at,
                required int ml,
                required IntakeSource source,
                Value<double?> bottleLevelAfter = const Value.absent(),
              }) => IntakeEntriesCompanion.insert(
                id: id,
                logicalDay: logicalDay,
                at: at,
                ml: ml,
                source: source,
                bottleLevelAfter: bottleLevelAfter,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$IntakeEntriesTable, IntakeRow>(table),
                  BaseReferences<_$RefillDatabase, $IntakeEntriesTable, IntakeRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$IntakeEntriesTableProcessedTableManager =
    ProcessedTableManager<
      _$RefillDatabase,
      $IntakeEntriesTable,
      IntakeRow,
      $$IntakeEntriesTableFilterComposer,
      $$IntakeEntriesTableOrderingComposer,
      $$IntakeEntriesTableAnnotationComposer,
      $$IntakeEntriesTableCreateCompanionBuilder,
      $$IntakeEntriesTableUpdateCompanionBuilder,
      (IntakeRow, BaseReferences<_$RefillDatabase, $IntakeEntriesTable, IntakeRow>),
      IntakeRow,
      PrefetchHooks Function()
    >;
typedef $$SupplementsTableCreateCompanionBuilder =
    SupplementsCompanion Function({
      Value<int> id,
      required String name,
      required String dose,
      required int minuteOfDay,
      required int weekdaysMask,
      Value<bool> active,
      Value<int?> stock,
      Value<int> warnAt,
      Value<int> pillsPerDose,
      Value<SupplementTiming> timing,
      Value<int?> apartFrom,
      Value<int> apartHours,
    });
typedef $$SupplementsTableUpdateCompanionBuilder =
    SupplementsCompanion Function({
      Value<int> id,
      Value<String> name,
      Value<String> dose,
      Value<int> minuteOfDay,
      Value<int> weekdaysMask,
      Value<bool> active,
      Value<int?> stock,
      Value<int> warnAt,
      Value<int> pillsPerDose,
      Value<SupplementTiming> timing,
      Value<int?> apartFrom,
      Value<int> apartHours,
    });

final class $$SupplementsTableReferences extends BaseReferences<_$RefillDatabase, $SupplementsTable, SupplementRow> {
  $$SupplementsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$SupplementLogsTable, List<SupplementLogRow>> _supplementLogsRefsTable(
    _$RefillDatabase db,
  ) => MultiTypedResultKey.fromTable(db.supplementLogs, aliasName: 'supplements__id__supplement_logs__supplement_id');

  $$SupplementLogsTableProcessedTableManager get supplementLogsRefs {
    final manager = $$SupplementLogsTableTableManager(
      $_db,
      $_db.supplementLogs,
    ).filter((f) => f.supplementId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_supplementLogsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$SupplementsTableFilterComposer extends Composer<_$RefillDatabase, $SupplementsTable> {
  $$SupplementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dose => $composableBuilder(column: $table.dose, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get minuteOfDay =>
      $composableBuilder(column: $table.minuteOfDay, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get weekdaysMask =>
      $composableBuilder(column: $table.weekdaysMask, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get stock => $composableBuilder(column: $table.stock, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get warnAt =>
      $composableBuilder(column: $table.warnAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pillsPerDose =>
      $composableBuilder(column: $table.pillsPerDose, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SupplementTiming, SupplementTiming, String> get timing =>
      $composableBuilder(column: $table.timing, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get apartFrom =>
      $composableBuilder(column: $table.apartFrom, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get apartHours =>
      $composableBuilder(column: $table.apartHours, builder: (column) => ColumnFilters(column));

  Expression<bool> supplementLogsRefs(Expression<bool> Function($$SupplementLogsTableFilterComposer f) f) {
    final $$SupplementLogsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.supplementLogs,
      getReferencedColumn: (t) => t.supplementId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SupplementLogsTableFilterComposer(
            $db: $db,
            $table: $db.supplementLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SupplementsTableOrderingComposer extends Composer<_$RefillDatabase, $SupplementsTable> {
  $$SupplementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dose =>
      $composableBuilder(column: $table.dose, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get minuteOfDay =>
      $composableBuilder(column: $table.minuteOfDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get weekdaysMask =>
      $composableBuilder(column: $table.weekdaysMask, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get stock =>
      $composableBuilder(column: $table.stock, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get warnAt =>
      $composableBuilder(column: $table.warnAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pillsPerDose =>
      $composableBuilder(column: $table.pillsPerDose, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get timing =>
      $composableBuilder(column: $table.timing, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get apartFrom =>
      $composableBuilder(column: $table.apartFrom, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get apartHours =>
      $composableBuilder(column: $table.apartHours, builder: (column) => ColumnOrderings(column));
}

class $$SupplementsTableAnnotationComposer extends Composer<_$RefillDatabase, $SupplementsTable> {
  $$SupplementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get dose => $composableBuilder(column: $table.dose, builder: (column) => column);

  GeneratedColumn<int> get minuteOfDay => $composableBuilder(column: $table.minuteOfDay, builder: (column) => column);

  GeneratedColumn<int> get weekdaysMask => $composableBuilder(column: $table.weekdaysMask, builder: (column) => column);

  GeneratedColumn<bool> get active => $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get stock => $composableBuilder(column: $table.stock, builder: (column) => column);

  GeneratedColumn<int> get warnAt => $composableBuilder(column: $table.warnAt, builder: (column) => column);

  GeneratedColumn<int> get pillsPerDose => $composableBuilder(column: $table.pillsPerDose, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SupplementTiming, String> get timing =>
      $composableBuilder(column: $table.timing, builder: (column) => column);

  GeneratedColumn<int> get apartFrom => $composableBuilder(column: $table.apartFrom, builder: (column) => column);

  GeneratedColumn<int> get apartHours => $composableBuilder(column: $table.apartHours, builder: (column) => column);

  Expression<T> supplementLogsRefs<T extends Object>(
    Expression<T> Function($$SupplementLogsTableAnnotationComposer a) f,
  ) {
    final $$SupplementLogsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.supplementLogs,
      getReferencedColumn: (t) => t.supplementId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SupplementLogsTableAnnotationComposer(
            $db: $db,
            $table: $db.supplementLogs,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SupplementsTableTableManager
    extends
        RootTableManager<
          _$RefillDatabase,
          $SupplementsTable,
          SupplementRow,
          $$SupplementsTableFilterComposer,
          $$SupplementsTableOrderingComposer,
          $$SupplementsTableAnnotationComposer,
          $$SupplementsTableCreateCompanionBuilder,
          $$SupplementsTableUpdateCompanionBuilder,
          (SupplementRow, $$SupplementsTableReferences),
          SupplementRow,
          PrefetchHooks Function({bool supplementLogsRefs})
        > {
  $$SupplementsTableTableManager(_$RefillDatabase db, $SupplementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SupplementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SupplementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SupplementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> dose = const Value.absent(),
                Value<int> minuteOfDay = const Value.absent(),
                Value<int> weekdaysMask = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int?> stock = const Value.absent(),
                Value<int> warnAt = const Value.absent(),
                Value<int> pillsPerDose = const Value.absent(),
                Value<SupplementTiming> timing = const Value.absent(),
                Value<int?> apartFrom = const Value.absent(),
                Value<int> apartHours = const Value.absent(),
              }) => SupplementsCompanion(
                id: id,
                name: name,
                dose: dose,
                minuteOfDay: minuteOfDay,
                weekdaysMask: weekdaysMask,
                active: active,
                stock: stock,
                warnAt: warnAt,
                pillsPerDose: pillsPerDose,
                timing: timing,
                apartFrom: apartFrom,
                apartHours: apartHours,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required String dose,
                required int minuteOfDay,
                required int weekdaysMask,
                Value<bool> active = const Value.absent(),
                Value<int?> stock = const Value.absent(),
                Value<int> warnAt = const Value.absent(),
                Value<int> pillsPerDose = const Value.absent(),
                Value<SupplementTiming> timing = const Value.absent(),
                Value<int?> apartFrom = const Value.absent(),
                Value<int> apartHours = const Value.absent(),
              }) => SupplementsCompanion.insert(
                id: id,
                name: name,
                dose: dose,
                minuteOfDay: minuteOfDay,
                weekdaysMask: weekdaysMask,
                active: active,
                stock: stock,
                warnAt: warnAt,
                pillsPerDose: pillsPerDose,
                timing: timing,
                apartFrom: apartFrom,
                apartHours: apartHours,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) =>
                    (e.readTable<$SupplementsTable, SupplementRow>(table), $$SupplementsTableReferences(db, table, e)),
              )
              .toList(),
          prefetchHooksCallback: ({supplementLogsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (supplementLogsRefs) db.supplementLogs],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (supplementLogsRefs)
                    await $_getPrefetchedDataByColumns<
                      SupplementRow,
                      $SupplementsTable,
                      SupplementLogRow,
                      $SupplementLogsTable
                    >(
                      currentTable: table,
                      referencedTable: $$SupplementsTableReferences._supplementLogsRefsTable(db),
                      managerFromTypedResult: (p0) => $$SupplementsTableReferences(db, table, p0).supplementLogsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'supplement_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$SupplementsTableProcessedTableManager =
    ProcessedTableManager<
      _$RefillDatabase,
      $SupplementsTable,
      SupplementRow,
      $$SupplementsTableFilterComposer,
      $$SupplementsTableOrderingComposer,
      $$SupplementsTableAnnotationComposer,
      $$SupplementsTableCreateCompanionBuilder,
      $$SupplementsTableUpdateCompanionBuilder,
      (SupplementRow, $$SupplementsTableReferences),
      SupplementRow,
      PrefetchHooks Function({bool supplementLogsRefs})
    >;
typedef $$SupplementLogsTableCreateCompanionBuilder =
    SupplementLogsCompanion Function({
      Value<int> id,
      required int supplementId,
      required int logicalDay,
      required SupplementStatus status,
      required DateTime at,
    });
typedef $$SupplementLogsTableUpdateCompanionBuilder =
    SupplementLogsCompanion Function({
      Value<int> id,
      Value<int> supplementId,
      Value<int> logicalDay,
      Value<SupplementStatus> status,
      Value<DateTime> at,
    });

final class $$SupplementLogsTableReferences
    extends BaseReferences<_$RefillDatabase, $SupplementLogsTable, SupplementLogRow> {
  $$SupplementLogsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SupplementsTable _supplementIdTable(_$RefillDatabase db) =>
      db.supplements.createAlias('supplement_logs__supplement_id__supplements__id');

  $$SupplementsTableProcessedTableManager get supplementId {
    final $_column = $_itemColumn<int>('supplement_id')!;

    final manager = $$SupplementsTableTableManager($_db, $_db.supplements).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_supplementIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$SupplementLogsTableFilterComposer extends Composer<_$RefillDatabase, $SupplementLogsTable> {
  $$SupplementLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get logicalDay =>
      $composableBuilder(column: $table.logicalDay, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SupplementStatus, SupplementStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  $$SupplementsTableFilterComposer get supplementId {
    final $$SupplementsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supplementId,
      referencedTable: $db.supplements,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SupplementsTableFilterComposer(
            $db: $db,
            $table: $db.supplements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SupplementLogsTableOrderingComposer extends Composer<_$RefillDatabase, $SupplementLogsTable> {
  $$SupplementLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get logicalDay =>
      $composableBuilder(column: $table.logicalDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  $$SupplementsTableOrderingComposer get supplementId {
    final $$SupplementsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supplementId,
      referencedTable: $db.supplements,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SupplementsTableOrderingComposer(
            $db: $db,
            $table: $db.supplements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SupplementLogsTableAnnotationComposer extends Composer<_$RefillDatabase, $SupplementLogsTable> {
  $$SupplementLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get logicalDay => $composableBuilder(column: $table.logicalDay, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SupplementStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  $$SupplementsTableAnnotationComposer get supplementId {
    final $$SupplementsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.supplementId,
      referencedTable: $db.supplements,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$SupplementsTableAnnotationComposer(
            $db: $db,
            $table: $db.supplements,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SupplementLogsTableTableManager
    extends
        RootTableManager<
          _$RefillDatabase,
          $SupplementLogsTable,
          SupplementLogRow,
          $$SupplementLogsTableFilterComposer,
          $$SupplementLogsTableOrderingComposer,
          $$SupplementLogsTableAnnotationComposer,
          $$SupplementLogsTableCreateCompanionBuilder,
          $$SupplementLogsTableUpdateCompanionBuilder,
          (SupplementLogRow, $$SupplementLogsTableReferences),
          SupplementLogRow,
          PrefetchHooks Function({bool supplementId})
        > {
  $$SupplementLogsTableTableManager(_$RefillDatabase db, $SupplementLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SupplementLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SupplementLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SupplementLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> supplementId = const Value.absent(),
                Value<int> logicalDay = const Value.absent(),
                Value<SupplementStatus> status = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
              }) => SupplementLogsCompanion(
                id: id,
                supplementId: supplementId,
                logicalDay: logicalDay,
                status: status,
                at: at,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int supplementId,
                required int logicalDay,
                required SupplementStatus status,
                required DateTime at,
              }) => SupplementLogsCompanion.insert(
                id: id,
                supplementId: supplementId,
                logicalDay: logicalDay,
                status: status,
                at: at,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SupplementLogsTable, SupplementLogRow>(table),
                  $$SupplementLogsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({supplementId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (supplementId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.supplementId,
                                referencedTable: $$SupplementLogsTableReferences._supplementIdTable(db),
                                referencedColumn: $$SupplementLogsTableReferences._supplementIdTable(db).id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SupplementLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$RefillDatabase,
      $SupplementLogsTable,
      SupplementLogRow,
      $$SupplementLogsTableFilterComposer,
      $$SupplementLogsTableOrderingComposer,
      $$SupplementLogsTableAnnotationComposer,
      $$SupplementLogsTableCreateCompanionBuilder,
      $$SupplementLogsTableUpdateCompanionBuilder,
      (SupplementLogRow, $$SupplementLogsTableReferences),
      SupplementLogRow,
      PrefetchHooks Function({bool supplementId})
    >;
typedef $$NotificationLogsTableCreateCompanionBuilder =
    NotificationLogsCompanion Function({
      Value<int> id,
      required NotificationKind kind,
      Value<int?> refId,
      required DateTime scheduledAt,
      Value<DateTime?> answeredAt,
      Value<bool> nudged,
    });
typedef $$NotificationLogsTableUpdateCompanionBuilder =
    NotificationLogsCompanion Function({
      Value<int> id,
      Value<NotificationKind> kind,
      Value<int?> refId,
      Value<DateTime> scheduledAt,
      Value<DateTime?> answeredAt,
      Value<bool> nudged,
    });

class $$NotificationLogsTableFilterComposer extends Composer<_$RefillDatabase, $NotificationLogsTable> {
  $$NotificationLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<NotificationKind, NotificationKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get refId => $composableBuilder(column: $table.refId, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get scheduledAt =>
      $composableBuilder(column: $table.scheduledAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get answeredAt =>
      $composableBuilder(column: $table.answeredAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get nudged =>
      $composableBuilder(column: $table.nudged, builder: (column) => ColumnFilters(column));
}

class $$NotificationLogsTableOrderingComposer extends Composer<_$RefillDatabase, $NotificationLogsTable> {
  $$NotificationLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get refId =>
      $composableBuilder(column: $table.refId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get scheduledAt =>
      $composableBuilder(column: $table.scheduledAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get answeredAt =>
      $composableBuilder(column: $table.answeredAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get nudged =>
      $composableBuilder(column: $table.nudged, builder: (column) => ColumnOrderings(column));
}

class $$NotificationLogsTableAnnotationComposer extends Composer<_$RefillDatabase, $NotificationLogsTable> {
  $$NotificationLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<NotificationKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<int> get refId => $composableBuilder(column: $table.refId, builder: (column) => column);

  GeneratedColumn<DateTime> get scheduledAt =>
      $composableBuilder(column: $table.scheduledAt, builder: (column) => column);

  GeneratedColumn<DateTime> get answeredAt =>
      $composableBuilder(column: $table.answeredAt, builder: (column) => column);

  GeneratedColumn<bool> get nudged => $composableBuilder(column: $table.nudged, builder: (column) => column);
}

class $$NotificationLogsTableTableManager
    extends
        RootTableManager<
          _$RefillDatabase,
          $NotificationLogsTable,
          NotificationLogRow,
          $$NotificationLogsTableFilterComposer,
          $$NotificationLogsTableOrderingComposer,
          $$NotificationLogsTableAnnotationComposer,
          $$NotificationLogsTableCreateCompanionBuilder,
          $$NotificationLogsTableUpdateCompanionBuilder,
          (NotificationLogRow, BaseReferences<_$RefillDatabase, $NotificationLogsTable, NotificationLogRow>),
          NotificationLogRow,
          PrefetchHooks Function()
        > {
  $$NotificationLogsTableTableManager(_$RefillDatabase db, $NotificationLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$NotificationLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$NotificationLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$NotificationLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<NotificationKind> kind = const Value.absent(),
                Value<int?> refId = const Value.absent(),
                Value<DateTime> scheduledAt = const Value.absent(),
                Value<DateTime?> answeredAt = const Value.absent(),
                Value<bool> nudged = const Value.absent(),
              }) => NotificationLogsCompanion(
                id: id,
                kind: kind,
                refId: refId,
                scheduledAt: scheduledAt,
                answeredAt: answeredAt,
                nudged: nudged,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required NotificationKind kind,
                Value<int?> refId = const Value.absent(),
                required DateTime scheduledAt,
                Value<DateTime?> answeredAt = const Value.absent(),
                Value<bool> nudged = const Value.absent(),
              }) => NotificationLogsCompanion.insert(
                id: id,
                kind: kind,
                refId: refId,
                scheduledAt: scheduledAt,
                answeredAt: answeredAt,
                nudged: nudged,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NotificationLogsTable, NotificationLogRow>(table),
                  BaseReferences<_$RefillDatabase, $NotificationLogsTable, NotificationLogRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$NotificationLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$RefillDatabase,
      $NotificationLogsTable,
      NotificationLogRow,
      $$NotificationLogsTableFilterComposer,
      $$NotificationLogsTableOrderingComposer,
      $$NotificationLogsTableAnnotationComposer,
      $$NotificationLogsTableCreateCompanionBuilder,
      $$NotificationLogsTableUpdateCompanionBuilder,
      (NotificationLogRow, BaseReferences<_$RefillDatabase, $NotificationLogsTable, NotificationLogRow>),
      NotificationLogRow,
      PrefetchHooks Function()
    >;
typedef $$BottlesTableCreateCompanionBuilder =
    BottlesCompanion Function({
      Value<int> id,
      required String name,
      required int ml,
      Value<bool> active,
      Value<int> sort,
    });
typedef $$BottlesTableUpdateCompanionBuilder =
    BottlesCompanion Function({Value<int> id, Value<String> name, Value<int> ml, Value<bool> active, Value<int> sort});

class $$BottlesTableFilterComposer extends Composer<_$RefillDatabase, $BottlesTable> {
  $$BottlesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get ml => $composableBuilder(column: $table.ml, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get sort => $composableBuilder(column: $table.sort, builder: (column) => ColumnFilters(column));
}

class $$BottlesTableOrderingComposer extends Composer<_$RefillDatabase, $BottlesTable> {
  $$BottlesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get ml => $composableBuilder(column: $table.ml, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get sort =>
      $composableBuilder(column: $table.sort, builder: (column) => ColumnOrderings(column));
}

class $$BottlesTableAnnotationComposer extends Composer<_$RefillDatabase, $BottlesTable> {
  $$BottlesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get ml => $composableBuilder(column: $table.ml, builder: (column) => column);

  GeneratedColumn<bool> get active => $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumn<int> get sort => $composableBuilder(column: $table.sort, builder: (column) => column);
}

class $$BottlesTableTableManager
    extends
        RootTableManager<
          _$RefillDatabase,
          $BottlesTable,
          BottleRow,
          $$BottlesTableFilterComposer,
          $$BottlesTableOrderingComposer,
          $$BottlesTableAnnotationComposer,
          $$BottlesTableCreateCompanionBuilder,
          $$BottlesTableUpdateCompanionBuilder,
          (BottleRow, BaseReferences<_$RefillDatabase, $BottlesTable, BottleRow>),
          BottleRow,
          PrefetchHooks Function()
        > {
  $$BottlesTableTableManager(_$RefillDatabase db, $BottlesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$BottlesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$BottlesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$BottlesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> ml = const Value.absent(),
                Value<bool> active = const Value.absent(),
                Value<int> sort = const Value.absent(),
              }) => BottlesCompanion(id: id, name: name, ml: ml, active: active, sort: sort),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String name,
                required int ml,
                Value<bool> active = const Value.absent(),
                Value<int> sort = const Value.absent(),
              }) => BottlesCompanion.insert(id: id, name: name, ml: ml, active: active, sort: sort),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$BottlesTable, BottleRow>(table),
                  BaseReferences<_$RefillDatabase, $BottlesTable, BottleRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$BottlesTableProcessedTableManager =
    ProcessedTableManager<
      _$RefillDatabase,
      $BottlesTable,
      BottleRow,
      $$BottlesTableFilterComposer,
      $$BottlesTableOrderingComposer,
      $$BottlesTableAnnotationComposer,
      $$BottlesTableCreateCompanionBuilder,
      $$BottlesTableUpdateCompanionBuilder,
      (BottleRow, BaseReferences<_$RefillDatabase, $BottlesTable, BottleRow>),
      BottleRow,
      PrefetchHooks Function()
    >;
typedef $$ReminderEventsTableCreateCompanionBuilder =
    ReminderEventsCompanion Function({Value<int> id, required int dayKey, required DateTime at, Value<bool> shown});
typedef $$ReminderEventsTableUpdateCompanionBuilder =
    ReminderEventsCompanion Function({Value<int> id, Value<int> dayKey, Value<DateTime> at, Value<bool> shown});

class $$ReminderEventsTableFilterComposer extends Composer<_$RefillDatabase, $ReminderEventsTable> {
  $$ReminderEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get shown => $composableBuilder(column: $table.shown, builder: (column) => ColumnFilters(column));
}

class $$ReminderEventsTableOrderingComposer extends Composer<_$RefillDatabase, $ReminderEventsTable> {
  $$ReminderEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get at =>
      $composableBuilder(column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get shown =>
      $composableBuilder(column: $table.shown, builder: (column) => ColumnOrderings(column));
}

class $$ReminderEventsTableAnnotationComposer extends Composer<_$RefillDatabase, $ReminderEventsTable> {
  $$ReminderEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get dayKey => $composableBuilder(column: $table.dayKey, builder: (column) => column);

  GeneratedColumn<DateTime> get at => $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<bool> get shown => $composableBuilder(column: $table.shown, builder: (column) => column);
}

class $$ReminderEventsTableTableManager
    extends
        RootTableManager<
          _$RefillDatabase,
          $ReminderEventsTable,
          ReminderEventRow,
          $$ReminderEventsTableFilterComposer,
          $$ReminderEventsTableOrderingComposer,
          $$ReminderEventsTableAnnotationComposer,
          $$ReminderEventsTableCreateCompanionBuilder,
          $$ReminderEventsTableUpdateCompanionBuilder,
          (ReminderEventRow, BaseReferences<_$RefillDatabase, $ReminderEventsTable, ReminderEventRow>),
          ReminderEventRow,
          PrefetchHooks Function()
        > {
  $$ReminderEventsTableTableManager(_$RefillDatabase db, $ReminderEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ReminderEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ReminderEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ReminderEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<int> dayKey = const Value.absent(),
                Value<DateTime> at = const Value.absent(),
                Value<bool> shown = const Value.absent(),
              }) => ReminderEventsCompanion(id: id, dayKey: dayKey, at: at, shown: shown),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required int dayKey,
                required DateTime at,
                Value<bool> shown = const Value.absent(),
              }) => ReminderEventsCompanion.insert(id: id, dayKey: dayKey, at: at, shown: shown),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ReminderEventsTable, ReminderEventRow>(table),
                  BaseReferences<_$RefillDatabase, $ReminderEventsTable, ReminderEventRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ReminderEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$RefillDatabase,
      $ReminderEventsTable,
      ReminderEventRow,
      $$ReminderEventsTableFilterComposer,
      $$ReminderEventsTableOrderingComposer,
      $$ReminderEventsTableAnnotationComposer,
      $$ReminderEventsTableCreateCompanionBuilder,
      $$ReminderEventsTableUpdateCompanionBuilder,
      (ReminderEventRow, BaseReferences<_$RefillDatabase, $ReminderEventsTable, ReminderEventRow>),
      ReminderEventRow,
      PrefetchHooks Function()
    >;

class $RefillDatabaseManager {
  final _$RefillDatabase _db;
  $RefillDatabaseManager(this._db);
  $$SettingsTableTableTableManager get settingsTable => $$SettingsTableTableTableManager(_db, _db.settingsTable);
  $$IntakeEntriesTableTableManager get intakeEntries => $$IntakeEntriesTableTableManager(_db, _db.intakeEntries);
  $$SupplementsTableTableManager get supplements => $$SupplementsTableTableManager(_db, _db.supplements);
  $$SupplementLogsTableTableManager get supplementLogs => $$SupplementLogsTableTableManager(_db, _db.supplementLogs);
  $$NotificationLogsTableTableManager get notificationLogs =>
      $$NotificationLogsTableTableManager(_db, _db.notificationLogs);
  $$BottlesTableTableManager get bottles => $$BottlesTableTableManager(_db, _db.bottles);
  $$ReminderEventsTableTableManager get reminderEvents => $$ReminderEventsTableTableManager(_db, _db.reminderEvents);
}
