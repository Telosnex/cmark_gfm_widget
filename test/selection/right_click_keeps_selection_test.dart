// A right click inside a selection keeps the selection.
//
// On macOS and iOS, SelectableRegion sends a select-word event on a right
// click. A Selectable that has the click point in its selection must keep
// the selection, as RenderParagraph does. Otherwise the context menu copies
// one word.
import 'package:cmark_gfm_widget/cmark_gfm_widget.dart';
import 'package:cmark_gfm_widget/src/render/code_block_lines.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide SelectionArea;

void main() {
  String? copied;
  setUp(() {
    copied = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  Widget harness(String markdown) {
    final snapshot = ParserController().parse(markdown);
    final theme = CmarkThemeData.fallback(ThemeData().textTheme);
    final widgets = const RenderPipeline().buildWidgets(
      snapshot,
      theme,
      RenderOptions(
        selectable: true,
        codeBlockWrapper: (child, _) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: child,
        ),
      ),
    );
    return MaterialApp(
      home: Scaffold(
        body: SelectionArea(
          child: SingleChildScrollView(
            child: SizedBox(
              width: 760,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: widgets,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> shortcut(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.meta);
    await tester.sendKeyEvent(key);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.meta);
    await tester.pump();
  }

  RenderCodeBlock block(WidgetTester tester) =>
      tester.renderObject<RenderCodeBlock>(find.byType(CodeBlockLines));

  // Global position of [x] on [line] of the block.
  Offset at(WidgetTester tester, int line, double x) {
    final render = block(tester);
    return render.localToGlobal(Offset(x, (line + 0.5) * render.lineHeight));
  }

  Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
    final gesture = await tester.startGesture(
      from,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    await gesture.moveTo(to);
    await tester.pump();
    await gesture.up();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> rightClick(WidgetTester tester, Offset position) async {
    final gesture = await tester.startGesture(
      position,
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await tester.pump();
    await gesture.up();
    await tester.pump();
  }

  const code = '```\nalpha beta\ngamma delta\nepsilon\n```';

  testWidgets('a select-word event inside the selection keeps it',
      (tester) async {
    await tester.pumpWidget(harness(code));
    await tester.pumpAndSettle();
    final render = block(tester);
    final advance = render.size.width / 'gamma delta'.length;
    render.dispatchSelectionEvent(
      SelectionEdgeUpdateEvent.forStart(
        globalPosition: at(tester, 0, 6.2 * advance),
      ),
    );
    render.dispatchSelectionEvent(
      SelectionEdgeUpdateEvent.forEnd(
        globalPosition: at(tester, 2, 3.2 * advance),
      ),
    );
    final before = render.value;
    expect(render.getSelectedContent()?.plainText, 'beta\ngamma delta\neps');

    render.dispatchSelectionEvent(
      SelectWordSelectionEvent(globalPosition: at(tester, 1, 2.5 * advance)),
    );

    expect(render.getSelectedContent()?.plainText, 'beta\ngamma delta\neps');
    // The geometry must not change: SelectableRegion clears every other
    // Selectable when it does.
    expect(render.value, before);
  });

  testWidgets('a select-word event outside the selection selects the word',
      (tester) async {
    await tester.pumpWidget(harness(code));
    await tester.pumpAndSettle();
    final render = block(tester);
    final advance = render.size.width / 'gamma delta'.length;
    render.dispatchSelectionEvent(
      SelectWordSelectionEvent(globalPosition: at(tester, 0, 2.5 * advance)),
    );
    expect(render.getSelectedContent()?.plainText, 'alpha');
    render.dispatchSelectionEvent(
      SelectWordSelectionEvent(globalPosition: at(tester, 2, 2.5 * advance)),
    );
    expect(render.getSelectedContent()?.plainText, 'epsilon');
  });

  testWidgets('a right click inside a code block selection keeps it',
      (tester) async {
    await tester.pumpWidget(harness(code));
    await tester.pumpAndSettle();
    final advance = block(tester).size.width / 'gamma delta'.length;
    await drag(
      tester,
      at(tester, 0, 6.2 * advance),
      at(tester, 2, 3.2 * advance),
    );
    await rightClick(tester, at(tester, 1, 2.5 * advance));
    await shortcut(tester, LogicalKeyboardKey.keyC);
    expect(copied, 'beta\ngamma delta\neps');
    await tester.pump(const Duration(seconds: 1));
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets(
      'a right click in a code block keeps a selection that '
      'starts in text', (tester) async {
    await tester.pumpWidget(harness('Before text.\n\n$code'));
    await tester.pumpAndSettle();
    final advance = block(tester).size.width / 'gamma delta'.length;
    await tester.tapAt(at(tester, 0, 2));
    await shortcut(tester, LogicalKeyboardKey.keyA);
    await rightClick(tester, at(tester, 1, 2.5 * advance));
    await shortcut(tester, LogicalKeyboardKey.keyC);
    expect(copied, 'Before text.\n\nalpha beta\ngamma delta\nepsilon');
    await tester.pump(const Duration(seconds: 1));
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a right click outside the selection selects the word',
      (tester) async {
    await tester.pumpWidget(harness(code));
    await tester.pumpAndSettle();
    final advance = block(tester).size.width / 'gamma delta'.length;
    await drag(tester, at(tester, 0, 0), at(tester, 0, 3.2 * advance));
    await rightClick(tester, at(tester, 2, 2.5 * advance));
    await shortcut(tester, LogicalKeyboardKey.keyC);
    expect(copied, 'epsilon');
    await tester.pump(const Duration(seconds: 1));
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a right click on inline math keeps a selection around it',
      (tester) async {
    await tester.pumpWidget(harness(r'Before $x + y$ after the math.'));
    await tester.pumpAndSettle();
    final math = find.byType(InlineMathSelectable);
    final text = find.textContaining('after', findRichText: true);
    final paragraph = tester.getRect(text.first);
    // Drag backward, from the end of the text to its start.
    await drag(
      tester,
      paragraph.centerLeft + const Offset(400, 0),
      paragraph.centerLeft + const Offset(1, 0),
    );
    await shortcut(tester, LogicalKeyboardKey.keyC);
    final selected = copied;
    expect(selected, startsWith('Before'));
    expect(selected, endsWith('after the math.'));
    await rightClick(tester, tester.getCenter(math));
    await shortcut(tester, LogicalKeyboardKey.keyC);
    expect(copied, selected);
    await tester.pump(const Duration(seconds: 1));
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a right click on unselected inline math selects it',
      (tester) async {
    await tester.pumpWidget(harness(r'Before $x + y$ after the math.'));
    await tester.pumpAndSettle();
    await rightClick(
        tester, tester.getCenter(find.byType(InlineMathSelectable)));
    await shortcut(tester, LogicalKeyboardKey.keyC);
    expect(copied, 'x + y');
    await tester.pump(const Duration(seconds: 1));
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
