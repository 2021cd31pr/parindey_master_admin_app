// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:parindey_admin/main.dart';
import 'package:parindey_admin/screens/admin_login_screen.dart';

void main() {
  testWidgets('master admin app requires OTP sign in', (
    WidgetTester tester,
  ) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ParindeyAdminApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
      'Parindey Master Admin',
    );
    expect(find.byType(AdminLoginScreen), findsOneWidget);
    expect(find.text('Master Admin Sign In'), findsOneWidget);
  });
}
