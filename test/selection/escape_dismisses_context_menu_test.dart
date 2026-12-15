// Escape closes the context menu of a SelectionArea.
//
// SelectableRegion maps DismissIntent to an action that hides a visible
// toolbar and passes the intent on otherwise, so that an enclosing route or
// dialog can still close on Escape.
import 'package:cmark_gfm_widget/cmark_gfm_widget.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide SelectionArea;

void main() {
  Widget harness({VoidCallback? onOuterDismiss}) {
    final snapshot = ParserController().parse('Alpha beta gamma.');
    final theme = CmarkThemeData.fallback(ThemeData().textTheme);
    final widgets = const RenderPipeline().buildWidgets(
      snapshot,
      theme,
      const RenderOptions(selectable: true),
    );
    return MaterialApp(
      home: Scaffold(
        body: Actions(
          actions: <Type, Action<Intent>>{
            DismissIntent: CallbackAction<DismissIntent>(
              onInvoke: (_) {
                onOuterDismiss?.call();
                return null;
              },
            ),
          },
          child: SelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: widgets,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> rightClick(WidgetTester tester, Offset position) async {
    final gesture = await tester.startGesture(
      position,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Offset wordCenter(WidgetTester tester) =>
      tester.getTopLeft(find.textContaining('Alpha', findRichText: true)) +
      const Offset(10, 8);

  testWidgets('Escape hides the context menu and keeps the selection',
      (tester) async {
    var outer = 0;
    await tester.pumpWidget(harness(onOuterDismiss: () => outer++));
    await tester.pumpAndSettle();
    // Select a word first: on Linux and Windows a right click does not.
    for (var i = 0; i < 2; i++) {
      final click = await tester.startGesture(
        wordCenter(tester),
        kind: PointerDeviceKind.mouse,
      );
      await click.up();
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    await rightClick(tester, wordCenter(tester));
    expect(find.text('Copy'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(find.text('Copy'), findsNothing);
    final paragraph = tester.renderObject<RenderParagraph>(
      find.textContaining('Alpha', findRichText: true).first,
    );
    expect(paragraph.selections, isNotEmpty);
    expect(outer, 0, reason: 'Escape that hides the menu stops there');
  },
      variant: TargetPlatformVariant.desktop(),
      // On web, SelectableRegion shows Flutter's menu only after
      // BrowserContextMenu.disableContextMenu() (the app does that). Widget
      // tests can't: the web engine drops every platform message in tests
      // (TestEnvironment.ignorePlatformMessages in platform_dispatcher.dart),
      // so disableContextMenu() never completes.
      skip: kIsWeb);

  testWidgets('Escape without a menu goes to the enclosing action',
      (tester) async {
    var outer = 0;
    await tester.pumpWidget(harness(onOuterDismiss: () => outer++));
    await tester.pumpAndSettle();
    await tester.tapAt(wordCenter(tester));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(outer, 1);
  }, variant: TargetPlatformVariant.desktop());
}
