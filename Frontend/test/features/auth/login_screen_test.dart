import 'package:derma_care/features/auth/presentation/providers/auth_provider_simple.dart';
import 'package:derma_care/features/auth/presentation/screens/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('invalid credentials appear on both login fields', (
    tester,
  ) async {
    const message =
        'Invalid credentials. Please verify your email/phone and password.';
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authProvider.overrideWith(_InvalidCredentialsAuth.new)],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'user@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'incorrect');
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Email/Phone no'), findsOneWidget);
    expect(find.text(message), findsNWidgets(3));
  });
}

class _InvalidCredentialsAuth extends Auth {
  @override
  Future<void> login(String phone, String password) async {
    state = const AuthState(
      error:
          'Invalid credentials. Please verify your email/phone and password.',
    );
  }
}
