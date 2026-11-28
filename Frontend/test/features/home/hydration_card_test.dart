import 'package:derma_care/features/home/domain/models/water_tracking.dart';
import 'package:derma_care/features/home/presentation/providers/water_tracking_provider.dart';
import 'package:derma_care/features/home/presentation/widgets/animated_water_glass.dart';
import 'package:derma_care/features/home/presentation/widgets/hydration_card_enhanced.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('glass animation continues past four quick additions', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: _WaterGlassHarness())),
      ),
    );

    for (var glass = 1; glass <= 5; glass++) {
      await tester.tap(find.byType(AnimatedWaterGlass));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('$glass'), findsOneWidget);
    }

    expect(find.text('62%'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('water-glass-fill'))).height,
      greaterThan(0),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('reminder button reflects enabled and disabled states', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          waterTrackingProvider.overrideWith(_FakeWaterTrackingNotifier.new),
        ],
        child: const MaterialApp(home: Scaffold(body: HydrationCardEnhanced())),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Enable Notifications'), findsOneWidget);
    await tester.tap(find.text('Enable Notifications'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Disable Notifications'), findsOneWidget);
    await tester.tap(find.text('Disable Notifications'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Enable Notifications'), findsOneWidget);
  });
}

class _WaterGlassHarness extends StatefulWidget {
  const _WaterGlassHarness();

  @override
  State<_WaterGlassHarness> createState() => _WaterGlassHarnessState();
}

class _WaterGlassHarnessState extends State<_WaterGlassHarness> {
  int _current = 0;

  @override
  Widget build(BuildContext context) {
    return AnimatedWaterGlass(
      current: _current,
      total: 8,
      onTap: () => setState(() => _current++),
    );
  }
}

class _FakeWaterTrackingNotifier extends WaterTrackingNotifier {
  bool _remindersEnabled = false;

  @override
  Future<WaterTracking> build() async => WaterTracking(
    date: DateTime(2026, 1, 1),
    glassesCompleted: 0,
    dailyGoal: 8,
    timestamps: const [],
  );

  @override
  bool get remindersEnabled => _remindersEnabled;

  @override
  Future<void> enableReminders() async {
    _remindersEnabled = true;
  }

  @override
  Future<void> disableReminders() async {
    _remindersEnabled = false;
  }
}
