enum BottleAnswer { empty, half, later }

class BottleUpdate {
  const BottleUpdate(this.loggedMl, this.levelAfter);

  final int loggedMl;
  final double levelAfter;
}

BottleUpdate applyBottleAnswer({
  required double level,
  required BottleAnswer answer,
  required int bottleMl,
}) {
  switch (answer) {
    case BottleAnswer.empty:
      return BottleUpdate((level * bottleMl).round(), 1.0);
    case BottleAnswer.half:
      if (level > 0.5) return BottleUpdate(((level - 0.5) * bottleMl).round(), 0.5);
      return BottleUpdate(0, level);
    case BottleAnswer.later:
      return BottleUpdate(0, level);
  }
}

BottleUpdate applyDayEndLevel({
  required double level,
  required double reportedLevel,
  required int bottleMl,
}) {
  final drunk = ((level - reportedLevel) * bottleMl).round();
  return BottleUpdate(drunk > 0 ? drunk : 0, reportedLevel);
}

/// Level the bottle shows after drinking [drinkMl] from [level], refilling to
/// full whenever it runs out. Exactly empty returns 0.
double levelAfterDrinking({
  required double level,
  required int drinkMl,
  required int bottleMl,
}) {
  var remaining = level * bottleMl - drinkMl;
  if (remaining.abs() < 1e-6) return 0;
  while (remaining < 0) {
    remaining += bottleMl;
  }
  return remaining / bottleMl;
}
