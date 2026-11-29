import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:whats_in_store_app/pages/reset_password_page.dart';
import 'package:whats_in_store_app/pages/sign_in_page.dart';
import 'package:whats_in_store_app/theme.dart';

void main() {
  testWidgets('Forgot password opens the reset page with the email filled in', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildTheme(), home: const SignInPage()),
    );
    await tester.enterText(
      find.byKey(const ValueKey('email')),
      'sam@example.com',
    );
    await tester.tap(find.byKey(const ValueKey('forgot_password')));
    await tester.pumpAndSettle();

    expect(find.byType(ResetPasswordPage), findsOneWidget);
    expect(find.text('sam@example.com'), findsOneWidget);
    expect(find.text('Send code'), findsOneWidget);
  });

  testWidgets('Forgot password is hidden while creating an account', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildTheme(), home: const SignInPage()),
    );
    expect(find.byKey(const ValueKey('forgot_password')), findsOneWidget);
    await tester.tap(find.text('New here? Create an account'));
    await tester.pump();
    expect(find.byKey(const ValueKey('forgot_password')), findsNothing);
  });

  testWidgets('Reset page asks for a valid email before sending', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildTheme(), home: const ResetPasswordPage()),
    );
    await tester.tap(find.text('Send code'));
    await tester.pump();
    expect(find.text('Enter your email'), findsOneWidget);
  });
}
