import 'package:avatar_generator/app/avatar/avatar_export.dart';
import 'package:avatar_generator/app/avatar/avatar_store.dart';
import 'package:avatar_generator/app/avatar/avatar_styles.dart';
import 'package:avatar_generator/app/home/home_view.dart';
import 'package:avatar_generator/app/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_di/just_di.dart';
import 'package:material_ui/material_ui.dart';

import 'fakes.dart';

void main() {
  late FakeDiceBearApi api;
  late AvatarStore store;
  late FakeExporter exporter;

  void register({bool canShare = true}) {
    api = FakeDiceBearApi();
    store = AvatarStore(api: api);
    exporter = FakeExporter(canShare: canShare);
    JustDi.registerSingleton<AvatarStore>(
      store,
      dispose: (store) => store.dispose(),
    );
    JustDi.registerSingleton<AvatarExporter>(exporter);
  }

  setUp(register);
  tearDown(JustDi.reset);

  // The spinner and the SVG decoder never settle, so pump fixed steps.
  Future<void> pumpHome(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    Brightness brightness = Brightness.light,
    bool load = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(theme: buildTheme(brightness), home: const HomeView()),
    );
    if (load) await store.generate();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('shows the avatar, its credit, and share and save', (
    tester,
  ) async {
    await pumpHome(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(
      find.text('Adventurer by Lisa Wischofsky, CC BY 4.0'),
      findsOneWidget,
    );
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets('shows a spinner while the avatar loads', (tester) async {
    await pumpHome(tester, load: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Save'), findsNothing);
  });

  testWidgets('generates the typed name, by button or Enter', (tester) async {
    await pumpHome(tester);
    await tester.enterText(find.byType(TextField), 'Ann Lee');
    await tester.tap(find.text('Generate'));
    await tester.pump();
    expect(api.calls.last, (avatarStyles.first, 'Ann Lee'));

    await tester.enterText(find.byType(TextField), 'Bo');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(api.calls.last, (avatarStyles.first, 'Bo'));
  });

  testWidgets('choosing a style generates it straight away', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Avataaars'));
    await tester.pump();
    expect(api.calls.last, ('avataaars', ''));
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Avataaars'))
          .selected,
      isTrue,
    );
  });

  testWidgets('offers to try again when the avatar does not load', (
    tester,
  ) async {
    api.handler = (_, _) async => throw Exception('offline');
    await pumpHome(tester);
    expect(find.textContaining('Could not load the avatar'), findsOneWidget);

    api.handler = (_, _) async => sampleSvg();
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(SvgPicture), findsOneWidget);
  });

  testWidgets('Save says where the avatar went', (tester) async {
    await pumpHome(tester);
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump();
    expect(exporter.saved.single.style, avatarStyles.first);
    expect(find.text('Saved to Pictures/Avatar Generator'), findsOneWidget);
  });

  testWidgets('Save passes on why the gallery refused', (tester) async {
    await pumpHome(tester);
    exporter.onSave = (_) => throw PlatformException(
      code: 'PERMISSION_DENIED',
      message: 'Allow storage access in the app settings to save avatars.',
    );
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Allow storage access in the app settings to save avatars.'),
      findsOneWidget,
    );
  });

  testWidgets('Share hands the avatar to the share sheet', (tester) async {
    await pumpHome(tester);
    await tester.enterText(find.byType(TextField), 'Ann');
    await tester.tap(find.text('Generate'));
    await tester.pump();
    await tester.pump();
    await tester.tap(find.text('Share'));
    await tester.pump();
    expect(exporter.shared.single.name, 'Ann');
  });

  testWidgets('leaves Share out where files cannot be shared', (tester) async {
    JustDi.reset();
    register(canShare: false);
    await pumpHome(tester);
    expect(find.text('Share'), findsNothing);
    expect(find.text('Save'), findsOneWidget);
  });

  group('layout', () {
    for (final (label, size) in [
      ('a small phone', const Size(320, 640)),
      ('a phone', const Size(390, 844)),
      ('a phone on its side', const Size(844, 390)),
      ('a desktop window', const Size(1280, 720)),
    ]) {
      for (final brightness in Brightness.values) {
        testWidgets('fits $label in ${brightness.name} mode', (tester) async {
          await pumpHome(tester, size: size, brightness: brightness);
          expect(tester.takeException(), isNull);
          expect(find.text('Generate'), findsOneWidget);
        });
      }
    }

    testWidgets('puts the controls beside the avatar in a wide window', (
      tester,
    ) async {
      await pumpHome(tester, size: const Size(1280, 720));
      expect(find.byType(ChoiceChip), findsNWidgets(avatarStyles.length));
      // The avatar on the left, as tall as the window allows; the name and
      // styles on the right.
      final card = tester.getRect(find.byType(Card));
      expect(card.height, greaterThan(600));
      expect(card.right, lessThan(tester.getRect(find.byType(TextField)).left));
      expect(
        card.right,
        lessThan(tester.getRect(find.byType(ChoiceChip).first).left),
      );
    });

    testWidgets('keeps the name field focused when the keyboard opens', (
      tester,
    ) async {
      await pumpHome(tester);
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);

      // The keyboard takes 340 px, so the page switches to scrolling.
      tester.view.viewInsets = const FakeViewPadding(bottom: 340);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      await tester.pump();

      expect(tester.takeException(), isNull);
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.focusNode.hasFocus, isTrue);
      expect(
        tester.getSize(find.byType(Card)).height,
        HomeView.scrollingAvatarHeight,
      );
    });
  });
}
