import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memento/features/command_center/domain/founder_metrics_utils.dart';
import 'package:memento/features/tasks/presentation/widgets/strict_completion_gate_sheet.dart';

void main() {
  group('FounderMetricsUtils', () {
    test('1M Dec 31, 2027 run-rate calculation', () {
      final stats = FounderMetricsUtils.compute1MTargetStats(
        currentRevenue: 250000,
        now: DateTime(2026, 12, 31),
        startDate: DateTime(2026, 12, 1),
      );
      expect(stats.daysRemaining, 365);
      expect(stats.requiredDailyRunRate, closeTo(750000 / 365, 1.0));
      expect(stats.isAhead, isTrue);
    });

    test('evaluateAnswersOffline blocks vague answers (< 7.0) and passes concrete proof (>= 7.0)', () {
      final weak = FounderMetricsUtils.evaluateAnswersOffline(['later', 'maybe', 'none']);
      expect(weak.passed, isFalse);
      expect(weak.score, lessThan(7.0));

      final strong = FounderMetricsUtils.evaluateAnswersOffline([
        'Shipped PR #42 with 144 passing unit tests',
        'Verified zero edge cases on Android 15 build',
        'Updated docs/report.md and deployed config',
      ]);
      expect(strong.passed, isTrue);
      expect(strong.score, greaterThanOrEqualTo(7.0));
    });
  });

  testWidgets('StrictCompletionGateSheet blocks completion when score < 7.0', (tester) async {
    bool completed = false;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: StrictCompletionGateSheet(
              userId: 'u1',
              entityType: 'task',
              entityId: 't1',
              title: 'Ship Auth',
              roleTag: 'Engineer',
              onVerifiedComplete: () async {
                completed = true;
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'maybe');
    await tester.enterText(fields.at(1), 'later');
    await tester.enterText(fields.at(2), 'none');
    await tester.tap(find.text('Verify & Complete'));
    await tester.pumpAndSettle();

    expect(completed, isFalse);
    expect(find.textContaining('Blocked'), findsOneWidget);
  });
}
