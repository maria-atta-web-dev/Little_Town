import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_little_town/presentation/screens/start_menu_screen.dart';

void main() {
  testWidgets('StartMenuScreen renders title and start button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: StartMenuScreen()));

    expect(find.text('My Little Town: Pixel Days'), findsOneWidget);
    expect(find.text('Start Game'), findsOneWidget);
  });

  testWidgets('StartGame navigates to the game route', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        routes: <String, WidgetBuilder>{
          '/game': (_) =>
              const Scaffold(body: Center(child: Text('GameScreen'))),
        },
        home: const StartMenuScreen(),
      ),
    );

    await tester.tap(find.text('Start Game'));
    await tester.pumpAndSettle();

    expect(find.text('GameScreen'), findsOneWidget);
  });
}
