import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neuro_nurture/games/matching_colour.dart';
import 'package:neuro_nurture/games/matching_shape.dart';
import 'package:neuro_nurture/games/sorting_number.dart';
import 'package:neuro_nurture/main.dart';
import 'package:neuro_nurture/pages/dashboard_page.dart';
import 'package:neuro_nurture/pages/game_page.dart';
import 'package:neuro_nurture/pages/login_page.dart';
import 'package:neuro_nurture/pages/main_page.dart';
import 'package:neuro_nurture/pages/signup_page.dart';
import 'package:neuro_nurture/pages/start_page.dart';
import 'package:neuro_nurture/services/backend.dart';
import 'package:shared_preferences/shared_preferences.dart';

const uid = 'parent1';
late FakeFirebaseFirestore db;

void signIn(bool signedIn) => Backend.testAuth = MockFirebaseAuth(
      signedIn: signedIn,
      mockUser: MockUser(uid: uid, email: 'parent@example.com'),
    );

Future<void> addScore(String game, int score, DateTime time) => db
    .collection('game_scores')
    .add({'userId': uid, 'gameName': game, 'score': score, 'timestamp': Timestamp.fromDate(time)});

Future<List<Map<String, dynamic>>> savedScores() async =>
    (await db.collection('game_scores').get()).docs.map((d) => d.data()).toList();

Future<String?> savedPin() async => (await db.collection('users').doc(uid).get()).data()?['parentalPin'] as String?;

Future<void> open(WidgetTester tester, Widget page, {Size size = const Size(800, 360)}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  // Opened from another page, so the games have somewhere to go back to
  await tester.pumpWidget(MaterialApp(
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
        child: const Text('open'),
      ),
    ),
  ));
  await tester.tap(find.text('open'));
  await settle(tester);
}

/// Some pages have endless animations, so pumpAndSettle would never return.
Future<void> settle(WidgetTester tester, [int tenths = 15]) async {
  for (int i = 0; i < tenths; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Leaves the page and lets its last timers finish.
Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 10));
}

Finder picture(String path) => find.byWidgetPredicate(
    (w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == path);

Future<void> drag(WidgetTester tester, Finder from, Finder to) async {
  final gesture = await tester.startGesture(tester.getCenter(from));
  await tester.pump();
  await gesture.moveTo(tester.getCenter(to));
  await tester.pump();
  await gesture.up();
  await settle(tester, 5);
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // The normal test font is much wider than the one on a phone
    final flutter = Platform.environment['FLUTTER_ROOT'];
    final font = File('$flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf');
    if (font.existsSync()) {
      final bytes = font.readAsBytes().then((b) => ByteData.view(b.buffer));
      for (final family in ['Roboto', 'Inter', 'Fredoka One']) {
        await (FontLoader(family)..addFont(bytes)).load();
      }
    }
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    for (final name in ['xyz.luan/audioplayers', 'xyz.luan/audioplayers.global']) {
      messenger.setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
    db = FakeFirebaseFirestore();
    Backend.testFirestore = db;
    signIn(true);
  });

  group('Login', () {
    testWidgets('a logged-in parent goes straight to the start page', (tester) async {
      await tester.pumpWidget(const MyApp());
      await settle(tester);
      expect(find.byType(StartPage), findsOneWidget);
      await close(tester);
    });

    testWidgets('without a login the login page opens', (tester) async {
      signIn(false);
      await tester.pumpWidget(const MyApp());
      await settle(tester);
      expect(find.byType(LoginPage), findsOneWidget);
      await close(tester);
    });

    testWidgets('a first login asks for a PIN and saves it', (tester) async {
      signIn(false);
      await open(tester, const LoginPage(), size: const Size(900, 700));
      await tester.enterText(find.byType(TextField).at(0), 'parent@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'secret1');
      await tester.tap(find.text('Log In'));
      await settle(tester);
      expect(find.text('Set Parental PIN'), findsOneWidget);

      Finder field(int i) => find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)).at(i);
      await tester.enterText(field(0), '12ab34');
      await tester.enterText(field(1), '1235');
      await tester.tap(find.text('Set PIN'));
      await settle(tester, 3);
      expect(find.text('PINs do not match.'), findsOneWidget);

      await tester.enterText(field(0), '1234');
      await tester.enterText(field(1), '1234');
      await tester.tap(find.text('Set PIN'));
      await settle(tester);
      expect(await savedPin(), '1234');
      expect(find.byType(StartPage), findsOneWidget);
      await close(tester);
    });
  });

  group('Parental PIN', () {
    Future<void> enterPin(WidgetTester tester, String pin) async {
      await tester.enterText(find.byType(TextField), pin);
      await tester.tap(find.text('Submit'));
      await settle(tester);
    }

    testWidgets('only the right PIN opens the dashboard', (tester) async {
      await db.collection('users').doc(uid).set({'parentalPin': '1234'});
      await open(tester, const MainPage());
      await tester.tap(find.text('DASHBOARD'));
      await settle(tester);
      await enterPin(tester, '9999');
      expect(find.text('Incorrect PIN!'), findsOneWidget);
      await enterPin(tester, '1234');
      expect(find.byType(DashboardPage), findsOneWidget);
      await close(tester);
    });

    testWidgets('a parent without a PIN can set one, with the account password', (tester) async {
      await open(tester, const MainPage(), size: const Size(900, 700));
      await tester.tap(find.text('DASHBOARD'));
      await settle(tester);
      await enterPin(tester, '1234');
      expect(find.byType(DashboardPage), findsNothing);
      expect(find.text('Your account password'), findsOneWidget);

      await tester.enterText(find.byType(TextField).at(1), '4321');
      await tester.enterText(find.byType(TextField).at(2), '4321');
      await tester.tap(find.text('Set PIN'));
      await settle(tester, 3);
      expect(find.text('Please enter your account password.'), findsOneWidget);
      expect(await savedPin(), isNull);

      await tester.enterText(find.byType(TextField).at(0), 'secret1');
      await tester.tap(find.text('Set PIN'));
      await settle(tester);
      expect(await savedPin(), '4321');
      expect(find.byType(DashboardPage), findsOneWidget);
      await close(tester);
    });
  });

  testWidgets('the dashboard counts every game, not only the last 10', (tester) async {
    for (int day = 1; day <= 12; day++) {
      await addScore('Colour Match', day == 1 ? 100 : 40, DateTime(2026, 1, day));
    }
    await addScore('Group the Shapes', 3, DateTime(2026, 1, 1));
    await db.collection('game_scores').add({'userId': 'someone else', 'gameName': 'Sort the Numbers', 'score': 77});
    await open(tester, const DashboardPage());
    expect(find.text('12'), findsOneWidget);
    expect(find.text('45.0%'), findsOneWidget); // average
    expect(find.text('100%'), findsOneWidget); // best
    expect(find.text('40%'), findsOneWidget); // last
    expect(find.text('50%'), findsNWidgets(2)); // 3 of 6 levels
    expect(find.textContaining('77'), findsNothing);
    await tester.tap(find.textContaining('Colour Match'));
    await settle(tester);
    expect(tester.takeException(), isNull);
    await close(tester);
  });

  testWidgets('tapping inside the settings keeps them open, outside closes them', (tester) async {
    await open(tester, const MainPage());
    await tester.tap(picture('assets/images/ui/setting icon.png'));
    await settle(tester);
    await tester.tap(find.text('Settings'));
    await settle(tester);
    expect(find.text('Music ON'), findsOneWidget);
    await tester.tapAt(const Offset(20, 340));
    await settle(tester);
    expect(find.text('Music ON'), findsNothing);
    await close(tester);
  });

  group('Shape game', () {
    const shapes = {'square3': 'squareCute1', 'triangle4': 'triangleCute1', 'circle1': 'circleCute1'};
    Finder shape(String name) => picture('assets/images/shapes/$name.png');

    testWidgets('all 6 levels give 6 points, also with the Back button', (tester) async {
      await open(tester, const ShapeGame());
      for (int level = 1; level <= 6; level++) {
        expect(find.text('Level: $level/6'), findsOneWidget);
        for (final entry in shapes.entries) {
          await drag(tester, shape(entry.value), shape(entry.key));
        }
        if (level == 3) {
          await tester.binding.handlePopRoute(); // closes the dialog like the phone's Back button
        } else if (level < 6) {
          await tester.tap(find.text('Next Level'));
        }
        await settle(tester, 5);
      }
      expect(find.textContaining('Your final score is: 6'), findsOneWidget);
      expect((await savedScores()).single, containsPair('score', 6));
      await tester.tap(find.text('Back to Game Page'));
      await settle(tester);
      expect(find.byType(ShapeGame), findsNothing);
      expect(find.text('open'), findsOneWidget);
      await close(tester);
    });

    testWidgets('five mistakes end the game and save it once', (tester) async {
      await open(tester, const ShapeGame());
      for (int i = 0; i < 5; i++) {
        await drag(tester, shape('squareCute1'), shape('circle1'));
      }
      expect(find.text('Game Over!'), findsOneWidget);
      expect(await savedScores(), hasLength(1));
      await close(tester);
    });
  });

  testWidgets('a number game without mistakes gives 100', (tester) async {
    await open(tester, const NumberSortingGame());
    for (int question = 1; question <= 8; question++) {
      final numbers = tester.widgetList<NumberCard>(find.byType(NumberCard)).map((c) => c.number).toList()..sort();
      final order = question <= 6 ? numbers : numbers.reversed.toList();
      for (int i = 0; i < order.length; i++) {
        await drag(tester, find.widgetWithText(NumberCard, '${order[i]}'), find.byType(DragTarget<int>).at(i));
      }
      if (question < 8) {
        await tester.tap(find.text(question == 6 ? 'Start Challenge' : 'Next Question'));
        await settle(tester, 10);
      }
    }
    expect(find.text('Your total score: 100 / 100'), findsOneWidget);
    expect((await savedScores()).single, containsPair('score', 100));
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(find.text('open'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a colour game without mistakes gives 100', (tester) async {
    const colours = {
      'apple': 'red', 'dragon': 'red', 'durian': 'green', 'turtle': 'green', 'blueberry': 'blue',
      'elephant': 'blue', 'orange': 'orange', 'tiger': 'orange', 'lemon': 'yellow', 'duck': 'yellow',
      'dragon fruit': 'pink', 'axolotl': 'pink', 'grape': 'purple', 'jellyfish': 'purple',
    };
    await open(tester, const MatchingColourScreen());
    for (int question = 1; question <= 7; question++) {
      await settle(tester, 50);
      final text = tester.widgetList<RichText>(find.byType(RichText)).map((t) => t.text.toPlainText()).firstWhere((t) => t.startsWith('Choose'));
      for (final entry in colours.entries) {
        if (!text.contains(entry.value.toUpperCase())) continue;
        for (final folder in ['fruits', 'animals']) {
          final item = picture('assets/images/$folder/${entry.key}.png');
          if (item.evaluate().isEmpty) continue;
          // The whole picture is on the screen
          expect(tester.getRect(item).bottom, lessThanOrEqualTo(360));
          expect(tester.getSize(item).height, greaterThan(60));
          if (find.byType(AlertDialog).evaluate().isNotEmpty) continue;
          await tester.tap(item);
          await settle(tester);
        }
      }
      if (question < 7) {
        await tester.tap(find.text('Next Question'));
        await settle(tester, 5);
      }
    }
    await settle(tester);
    expect(find.text('Your total score: 100 / 100'), findsOneWidget);
    expect((await savedScores()).single, containsPair('score', 100));
    await tester.tap(find.text('OK'));
    await settle(tester);
    expect(find.text('open'), findsOneWidget);
    await close(tester);
  });

  final pages = <String, Widget Function()>{
    'login': () => const LoginPage(),
    'sign up': () => const SignUpPage(),
    'start': () => const StartPage(),
    'menu': () => const MainPage(),
    'games': () => const GamePage(),
    'dashboard': () => const DashboardPage(),
    'shapes': () => const ShapeGame(),
    'colours': () => const MatchingColourScreen(),
    'numbers': () => const NumberSortingGame(),
  };
  for (final size in const [Size(568, 320), Size(640, 360), Size(800, 360), Size(1280, 800)]) {
    for (final page in pages.entries) {
      testWidgets('${page.key} fits on ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        await open(tester, page.value(), size: size);
        await settle(tester, 50);
        expect(tester.takeException(), isNull);
        await close(tester);
      });
    }
  }
}
