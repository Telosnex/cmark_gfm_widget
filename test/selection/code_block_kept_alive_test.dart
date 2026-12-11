// A code block in a list item that is kept alive off screen does not take a
// new selection.
//
// A list keeps an item with a selection alive when it scrolls out of view,
// and gives the item a zero paint transform. A drag elsewhere sends its
// selection edges to that item's selectables too. A code block must not
// claim an edge there: the selection would go to text that is not on screen,
// and the collapsed selection in it would keep the item alive for the next
// drag too.
import 'package:cmark_gfm_widget/cmark_gfm_widget.dart';
import 'package:cmark_gfm_widget/src/render/code_block_lines.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide SelectionArea;

void main() {
  final theme = CmarkThemeData.fallback(ThemeData().textTheme);

  Widget item(int index) {
    final snapshot = ParserController().parse(
      'Item $index paragraph text.\n\n```\ncode line $index\nsecond line\n```\n',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: const RenderPipeline().buildWidgets(
        snapshot,
        theme,
        const RenderOptions(selectable: true),
      ),
    );
  }

  Widget harness(ScrollController controller) => MaterialApp(
        home: Scaffold(
          body: SelectionArea(
            child: ListView.builder(
              controller: controller,
              itemCount: 60,
              itemBuilder: (context, index) => item(index),
            ),
          ),
        ),
      );

  Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
    final gesture = await tester.startGesture(
      from,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    for (var i = 1; i <= 4; i++) {
      await gesture.moveTo(Offset.lerp(from, to, i / 4)!);
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
  }

  Iterable<RenderParagraph> paragraphs(WidgetTester tester) =>
      tester.allRenderObjects.whereType<RenderParagraph>();

  RenderParagraph paragraph(WidgetTester tester, String prefix) =>
      paragraphs(tester)
          .firstWhere((p) => p.text.toPlainText().startsWith(prefix));

  String selected(RenderParagraph p) {
    final text = p.text.toPlainText();
    return p.selections.map((r) => text.substring(r.start, r.end)).join();
  }

  // Drags across the first word of the paragraph that starts with [prefix].
  Future<String> dragFirstWord(WidgetTester tester, String prefix) async {
    final p = paragraph(tester, prefix);
    final box = p
        .getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 4))
        .single
        .toRect();
    await drag(
      tester,
      p.localToGlobal(Offset(box.left + 1, box.center.dy)),
      p.localToGlobal(Offset(box.right - 1, box.center.dy)),
    );
    return selected(paragraph(tester, prefix));
  }

  RenderCodeBlock codeBlock(WidgetTester tester, int index) => tester
      .renderObjectList<RenderCodeBlock>(find.byType(CodeBlockLines))
      .firstWhere(
        (b) => b.lines.first.toPlainText() == 'code line $index',
      );

  for (final inCode in [false, true]) {
    final where = inCode ? 'a code block' : 'a paragraph';
    testWidgets(
        'after a selection in $where scrolls out of view, a drag selects',
        (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(harness(controller));

      if (inCode) {
        final block = codeBlock(tester, 0);
        await drag(
          tester,
          block.localToGlobal(Offset(1, block.lineHeight / 2)),
          block.localToGlobal(Offset(40, block.lineHeight / 2)),
        );
        expect(block.getSelectedContent()?.plainText, isNotEmpty);
      } else {
        expect(await dragFirstWord(tester, 'Item 0 '), 'Item');
      }

      // Item 0 keeps its selection and stays alive, out of view.
      controller.jumpTo(3000);
      await tester.pumpAndSettle();
      expect(
        paragraph(tester, 'Item 0 ').getTransformTo(null).storage,
        everyElement(0),
        reason: 'item 0 is kept alive and not painted',
      );
      final visible = paragraphs(tester)
          .firstWhere((p) {
            final top = p.localToGlobal(Offset.zero).dy;
            return p.text.toPlainText().startsWith('Item ') &&
                top > 100 &&
                top < 400;
          })
          .text
          .toPlainText();
      final prefix = visible.substring(0, visible.indexOf(' paragraph'));

      expect(await dragFirstWord(tester, '$prefix '), 'Item');
      // The drag before does not change the next one.
      expect(await dragFirstWord(tester, '$prefix '), 'Item');
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  }
}
