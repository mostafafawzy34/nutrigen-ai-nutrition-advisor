// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

// import 'package:flutter/material.dart';
// import 'package:flutter_test/flutter_test.dart';

// import 'package:nutrigen/main.dart';

// void main() {
//   testWidgets('Counter increments smoke test', (WidgetTester tester) async {
//     // Build our app and trigger a frame.
//     await tester.pumpWidget(const MyApp());

//     // Verify that our counter starts at 0.
//     expect(find.text('0'), findsOneWidget);
//     expect(find.text('1'), findsNothing);

//     // Tap the '+' icon and trigger a frame.
//     await tester.tap(find.byIcon(Icons.add));
//     await tester.pump();

//     // Verify that our counter has incremented.
//     expect(find.text('0'), findsNothing);
//     expect(find.text('1'), findsOneWidget);
//   });
// }


import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

// Ensure this import matches your project name and main.dart location
import 'package:nutrigen/main.dart';
import 'package:nutrigen/providers/theme_manager.dart';

void main() {
  testWidgets('Nutrigen Login Screen Load Test', (WidgetTester tester) async {
    // 1. Build our app inside the ChangeNotifierProvider 
    // This is necessary because your Main.dart uses Provider
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => ThemeManager(),
        child: const NutrigenApp(),
      ),
    );

    // 2. Verify that the Login Screen elements appear
    // We look for the "Nutrigen" title instead of a counter '0'
    expect(find.text('Nutrigen'), findsOneWidget);
    
    // Check if the login button or text fields exist
    expect(find.text('Login'), findsWidgets);
    expect(find.byIcon(Icons.email_outlined), findsOneWidget);

    // 3. Optional: Verify the app starts in a specific theme mode
    final BuildContext context = tester.element(find.byType(NutrigenApp));
    expect(Theme.of(context).brightness, Brightness.light);
  });
}