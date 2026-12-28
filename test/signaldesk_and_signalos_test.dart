import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memento/core/widgets/signal_desk_logo.dart';
import 'package:memento/features/signalos/domain/entities/signalos_models.dart';

void main() {
  testWidgets('SignalDeskLogo renders without error', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: SignalDeskLogo(size: 64)),
        ),
      ),
    );
    expect(find.byType(SignalDeskLogo), findsOneWidget);
  });

  test('SignalOsPulse defaults to offline safely', () {
    const pulse = SignalOsPulse();
    expect(pulse.isOffline, isTrue);
    expect(pulse.pendingApprovals, 0);
    expect(pulse.mailboxLimits, [120, 120, 120, 35]);
  });
}
