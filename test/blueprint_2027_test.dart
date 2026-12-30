import 'package:flutter_test/flutter_test.dart';
import 'package:memento/core/data/blueprint_2027_seeder.dart';
import 'package:memento/core/data/masterplan_2027_seeder.dart';

void main() {
  test('Blueprint2027Seeder has 9 priorities, 8 separated projects, and 20 Dec 2027 criteria', () {
    expect(Blueprint2027Seeder.priorityHierarchy.length, 9);
    expect(Blueprint2027Seeder.projects.length, 8);
    expect(Blueprint2027Seeder.december2027Criteria.length, 20);

    final commercial = Blueprint2027Seeder.projects
        .where((p) => p.track == BlueprintTrack.commercialProduct)
        .toList();
    expect(commercial.length, 4);

    final privateTools = Blueprint2027Seeder.projects
        .where((p) => p.track == BlueprintTrack.privateTool)
        .toList();
    expect(privateTools.length, 2);

    final gourmet = Blueprint2027Seeder.projects
        .firstWhere((p) => p.id == 'bp_gourmet');
    expect(gourmet.horizon, GoalHorizon.deferredSeparate);
    expect(gourmet.horizon.isPenaltyEligible, isFalse);
  });

  test('WeeklyOsFocus maps all 7 weekdays accurately', () {
    expect(Blueprint2027Seeder.weeklyFocusForWeekday(DateTime.monday).gymSplit, 'Push');
    expect(Blueprint2027Seeder.weeklyFocusForWeekday(DateTime.tuesday).gymSplit, 'Pull');
    expect(Blueprint2027Seeder.weeklyFocusForWeekday(DateTime.wednesday).gymSplit, 'Legs');
    expect(Blueprint2027Seeder.weeklyFocusForWeekday(DateTime.thursday).gymSplit, 'Upper');
    expect(Blueprint2027Seeder.weeklyFocusForWeekday(DateTime.friday).gymSplit, 'Lower');
    expect(Blueprint2027Seeder.weeklyFocusForWeekday(DateTime.saturday).gymSplit, 'Cardio/Core/Mobility');
    expect(Blueprint2027Seeder.weeklyFocusForWeekday(DateTime.sunday).gymSplit, 'Recovery');
  });
}
