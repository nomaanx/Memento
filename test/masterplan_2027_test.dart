import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memento/core/data/masterplan_2027_seeder.dart';
import 'package:memento/core/widgets/signal_desk_logo.dart';

void main() {
  group('Masterplan2027Seeder', () {
    test('contains all 16 categories with distinct SignalFoundry \$100k vs Personal 1M targets', () {
      expect(Masterplan2027Seeder.categories.length, 16);
      expect(Masterplan2027Seeder.signalFoundryCompanyTargetUsd, 100000.0);
      expect(Masterplan2027Seeder.personalStretchTarget, 1000000.0);

      final sf = Masterplan2027Seeder.categories
          .firstWhere((c) => c.id == 'mp_2027_06_signalfoundry');
      expect(sf.targetValue, 100000.0);
      expect(sf.hasComplianceBlocker, isTrue);
    });

    test('long_term_vision and deferred_separate are excluded from penalties', () {
      expect(GoalHorizon.active2027.isPenaltyEligible, isTrue);
      expect(GoalHorizon.stretch2027.isPenaltyEligible, isTrue);
      expect(GoalHorizon.longTermVision.isPenaltyEligible, isFalse);
      expect(GoalHorizon.deferredSeparate.isPenaltyEligible, isFalse);
    });
  });

  testWidgets('SignalDeskLogo renders in light and dark modes with wordmark', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              SignalDeskLogo(size: 40, showWordmark: true, onDark: false),
              SignalDeskLogo(size: 40, showWordmark: true, onDark: true),
              SignalDeskLogo(size: 24, compact: true),
            ],
          ),
        ),
      ),
    );
    expect(find.text('SIGNALDESK'), findsNWidgets(2));
    expect(find.text('2027 OS'), findsNWidgets(2));
  });
}
