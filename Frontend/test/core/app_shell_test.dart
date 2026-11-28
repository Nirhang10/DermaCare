import 'package:derma_care/core/routing/app_shell.dart';
import 'package:derma_care/features/home/presentation/widgets/routine_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:derma_care/features/routine/presentation/providers/routine_provider.dart';

void main() {
  testWidgets('routine opens checklist while bottom navigation stays', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        ShellRoute(
          builder: (context, state, child) =>
              AppShell(location: state.matchedLocation, child: child),
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const Scaffold(body: RoutineCard()),
            ),
            GoRoute(
              path: '/routine',
              builder: (context, state) => const Scaffold(
                body: Center(child: Text('Routine checklist')),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentRoutineProvider.overrideWith(
            (ref) async => const RoutineData(
              title: 'Patient routine',
              disclaimer: '',
              tasks: [
                RoutineTaskData(
                  id: 'task-1',
                  period: 'morning',
                  stepName: 'Sunscreen',
                  instructions: '',
                  productType: '',
                  isCompleted: false,
                ),
              ],
            ),
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    expect(find.byType(BottomNavigationBar), findsOneWidget);

    await tester.tap(find.text('View Full Routine'));
    await tester.pumpAndSettle();

    expect(find.text('Routine checklist'), findsOneWidget);
    expect(find.byType(BottomNavigationBar), findsOneWidget);
  });
}
