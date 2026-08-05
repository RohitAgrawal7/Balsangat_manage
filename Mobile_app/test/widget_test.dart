import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:student_management/screens/login_screen.dart';
import 'package:student_management/services/auth_service.dart';
import 'package:student_management/services/data_service.dart';

void main() {
  testWidgets('Shows login screen when not authenticated', (WidgetTester tester) async {
    AuthService.instance.clearForTest();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: AuthService.instance),
          ChangeNotifierProvider.value(value: DataService.instance),
        ],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    expect(find.text('Welcome back'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });
}
