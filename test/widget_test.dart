import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:slidingpuzzle/models/puzzle_model.dart';
import 'package:slidingpuzzle/screens/home_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('App home screen smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => PuzzleModel(),
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    expect(find.text('SLIDING PUZZLE'), findsOneWidget);
    expect(find.text('Start Game'), findsOneWidget);
    expect(find.text('TARGET'), findsOneWidget);
  });
}



