import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:memento/core/data/january_2027_plan_seeder.dart';
import 'package:memento/features/command_center/presentation/screens/january_2027_screen.dart';
import 'package:memento/features/discipline/penalty_engine.dart';

void main() {
  group('January2027PlanSeeder', () {
    test('workstreams sum to 352h (312h business/product + 40h BCA)', () {
      final total = January2027PlanSeeder.workstreams
          .fold<double>(0, (sum, ws) => sum + ws.targetHours);
      final bca = January2027PlanSeeder.workstreams
          .where((ws) => ws.category == 'education')
          .fold<double>(0, (sum, ws) => sum + ws.targetHours);
      final biz = total - bca;

      expect(January2027PlanSeeder.workstreams.length, 10);
      expect(total, 352.0);
      expect(biz, 312.0);
      expect(bca, 40.0);
    });

    test('SignalFoundry, Vela, and ERP sub-activities sum to 150h, 90h, 24h', () {
      double sumFor(String id) => January2027PlanSeeder.workstreams
          .firstWhere((ws) => ws.id == id)
          .activities
          .fold<double>(0, (sum, a) => sum + a.targetHours);

      expect(sumFor('ws_sf'), 150.0);
      expect(sumFor('ws_vela'), 90.0);
      expect(sumFor('ws_erp'), 24.0);
    });

    test('16:45-18:45 rotation maps Mon-Sat accurately', () {
      expect(January2027PlanSeeder.rotationForWeekday(DateTime.monday), 'Vela');
      expect(January2027PlanSeeder.rotationForWeekday(DateTime.tuesday), 'ERP');
      expect(January2027PlanSeeder.rotationForWeekday(DateTime.wednesday), 'Atlas');
      expect(January2027PlanSeeder.rotationForWeekday(DateTime.thursday), 'Vela');
      expect(January2027PlanSeeder.rotationForWeekday(DateTime.friday), 'ERP / Relay');
      expect(
        January2027PlanSeeder.rotationForWeekday(DateTime.saturday),
        'Vela / Sentinel / Private systems',
      );
    });
  });

  group('PenaltyEngine January 2027 protections', () {
    test('protected Sundays, sleep, prayer, gym, family, and breaks incur 0 penalty', () {
      for (final day in [3, 10, 17, 24, 31]) {
        expect(
          PenaltyEngine.isPenaltyEligible(
            status: 'pending',
            date: DateTime(2027, 1, day),
          ),
          isFalse,
        );
      }
      for (final cat in ['sleep', 'prayer', 'salah', 'gym', 'recovery', 'family', 'break']) {
        expect(
          PenaltyEngine.isPenaltyEligible(
            status: 'pending',
            category: cat,
            date: DateTime(2027, 1, 4),
          ),
          isFalse,
        );
      }
      expect(
        PenaltyEngine.isPenaltyEligible(
          status: 'pending',
          category: 'business',
          date: DateTime(2027, 1, 4),
        ),
        isTrue,
      );
    });
  });

  testWidgets('January2027Screen renders at 360x800 without overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: January2027Screen(),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(January2027Screen), findsOneWidget);
  });
}
