import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:slidingpuzzle/models/puzzle_model.dart';
import 'package:slidingpuzzle/screens/tutorial_screen.dart';
import 'package:slidingpuzzle/services/sound_service.dart';

Widget _wrap(Widget child) {
  return ChangeNotifierProvider(
    create: (_) => PuzzleModel(soundService: SoundService(createPlayers: false)),
    child: MaterialApp(home: child),
  );
}

Future<void> _setLargeSurface(WidgetTester tester) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(1200, 1000);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('tutorial initial state shows lesson 1 and highlighted move', (tester) async {
    await _setLargeSurface(tester);
    await tester.pumpWidget(_wrap(const TutorialScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Lesson 1 of 4'), findsOneWidget);
    expect(find.text('Lesson 1: Move a tile'), findsOneWidget);
    expect(find.text('Do the move'), findsOneWidget);
    expect(find.text('Skip Tutorial'), findsOneWidget);
  });

  testWidgets('correct tile move completes lesson 1 and unlocks next', (tester) async {
    await _setLargeSurface(tester);
    await tester.pumpWidget(_wrap(const TutorialScreen()));
    await tester.pumpAndSettle();

    // Lesson 1 board [1,2,3,4,6,5,7,8,0], highlighted/suggested is 5
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();

    expect(find.text('Great move!'), findsOneWidget);
    expect(find.text('Next Lesson'), findsOneWidget);
  });

  testWidgets('invalid tile selection shows friendly message and does not advance', (tester) async {
    await _setLargeSurface(tester);
    await tester.pumpWidget(_wrap(const TutorialScreen()));
    await tester.pumpAndSettle();

    // Tile 1 is not adjacent to empty in lesson 1 board [1,2,3,4,6,5,7,8,0]
    await tester.tap(find.text('1'));
    await tester.pumpAndSettle();

    expect(find.textContaining("can't move"), findsOneWidget);
    expect(find.text('Lesson 1 of 4'), findsOneWidget);
    expect(find.text('Do the move'), findsOneWidget);
  });

  testWidgets('wrong but movable tile is rejected when lesson requires suggested tile', (tester) async {
    await _setLargeSurface(tester);
    await tester.pumpWidget(_wrap(const TutorialScreen()));
    await tester.pumpAndSettle();

    // In lesson 1 board [1,2,3,4,6,5,7,8,0], tile 8 is movable but not suggested.
    await tester.tap(find.text('8'));
    await tester.pumpAndSettle();

    expect(find.text('Try the highlighted tile for this step.'), findsOneWidget);
    expect(find.text('Lesson 1 of 4'), findsOneWidget);
  });

  testWidgets('lesson progression reaches lesson 4', (tester) async {
    await _setLargeSurface(tester);
    await tester.pumpWidget(_wrap(const TutorialScreen()));
    await tester.pumpAndSettle();

    // Lesson 1: move 5
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next Lesson'));
    await tester.pumpAndSettle();

    expect(find.text('Lesson 2 of 4'), findsOneWidget);

    // Lesson 2: move 6
    await tester.tap(find.text('6'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next Lesson'));
    await tester.pumpAndSettle();

    expect(find.text('Lesson 3 of 4'), findsOneWidget);

    // Lesson 3: any valid move (2 is suggested/valid)
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next Lesson'));
    await tester.pumpAndSettle();

    expect(find.text('Lesson 4 of 4'), findsOneWidget);
    expect(find.text('Lesson 4: Complete a small practice puzzle'), findsOneWidget);
  });

  testWidgets('practice puzzle completion shows congratulation and start playing', (tester) async {
    await _setLargeSurface(tester);
    await tester.pumpWidget(_wrap(const TutorialScreen()));
    await tester.pumpAndSettle();

    // Lesson 1
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next Lesson'));
    await tester.pumpAndSettle();
    // Lesson 2
    await tester.tap(find.text('6'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next Lesson'));
    await tester.pumpAndSettle();
    // Lesson 3 (any valid move)
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next Lesson'));
    await tester.pumpAndSettle();

    // Lesson 4 predetermined board [1,2,3,4,0,6,7,5,8], solve by moving 5 then 8
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    expect(find.text('Well done!'), findsNothing);

    await tester.tap(find.text('8'));
    await tester.pumpAndSettle();

    expect(find.text('Well done!'), findsOneWidget);
    expect(find.text("You've learned how to play Sliding Puzzle."), findsOneWidget);
    expect(find.text('Start Playing'), findsOneWidget);
    expect(find.text('Replay Tutorial'), findsOneWidget);
  });

  testWidgets('skip tutorial marks tutorial as seen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _setLargeSurface(tester);
    await tester.pumpWidget(_wrap(const TutorialScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip Tutorial'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(TutorialScreen.seenKey), isTrue);
  });

  testWidgets('start playing marks tutorial as seen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await _setLargeSurface(tester);
    await tester.pumpWidget(_wrap(const TutorialScreen()));
    await tester.pumpAndSettle();

    // Complete to end quickly
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next Lesson'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('6'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next Lesson'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next Lesson'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('8'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Start Playing'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(TutorialScreen.seenKey), isTrue);
  });

  testWidgets('tutorial does not change normal game model state', (tester) async {
    await _setLargeSurface(tester);
    final model = PuzzleModel(soundService: SoundService(createPlayers: false));
    model.startNewGame(size: 3);

    final movesBefore = model.moves;
    final boardBefore = List<int>.from(model.board);
    final statusBefore = model.status;
    final difficultyBefore = model.difficulty;
    final sizeBefore = model.size;

    await tester.pumpWidget(
      ChangeNotifierProvider<PuzzleModel>.value(
        value: model,
        child: const MaterialApp(home: TutorialScreen()),
      ),
    );
    await tester.pumpAndSettle();

    // Perform tutorial moves (lesson 1 + lesson 2)
    await tester.tap(find.text('5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next Lesson'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('6'));
    await tester.pumpAndSettle();

    // Tutorial interactions must not affect normal game state.
    expect(model.moves, movesBefore);
    expect(model.board, boardBefore);
    expect(model.status, statusBefore);
    expect(model.difficulty, difficultyBefore);
    expect(model.size, sizeBefore);

    model.dispose();
  });
}

