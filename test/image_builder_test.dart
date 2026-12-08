import 'package:cmark_gfm_widget/cmark_gfm_widget.dart';
import 'package:cmark_gfm_widget/src/flutter/selectable_region.dart' as region;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide SelectionArea;
import 'package:pixel_snap_fork/material.dart' as ps;

/// A 50x200 box for every image, recording what the package passed.
class _Recorder {
  final seen = <CmarkImageData>[];

  Widget? build(CmarkImageData image) {
    seen.add(image);
    if (image.url.startsWith('blocked:')) return null;
    return SizedBox(
        key: ValueKey('image:${image.url}'), width: 50, height: 200);
  }
}

Widget _harness(
  String markdown, {
  CmarkImageBuilder? imageBuilder,
  bool renderImages = false,
  bool selectable = false,
  double width = 400,
}) {
  final snapshot = ParserController().parse(markdown);
  final theme = _theme();
  final widgets = const RenderPipeline().buildWidgets(
    snapshot,
    theme,
    RenderOptions(
      selectable: selectable,
      imageBuilder: imageBuilder,
      // ignore: deprecated_member_use_from_same_package
      renderImages: renderImages,
    ),
  );
  final column = Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: widgets,
  );
  return MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: selectable ? SelectionArea(child: column) : column,
        ),
      ),
    ),
  );
}

/// The fallback theme in a test has only colors; give the paragraph the
/// size and line height an app theme has, so the strut matches the text.
CmarkThemeData _theme() => CmarkThemeData.fallback(ThemeData().textTheme)
    .copyWith(paragraphTextStyle: const TextStyle(fontSize: 14, height: 1.4));

Rect _rectOfText(WidgetTester tester, String text) {
  final paragraph = tester.allRenderObjects
      .whereType<RenderParagraph>()
      .firstWhere((p) => p.text.toPlainText().contains(text));
  return paragraph.localToGlobal(Offset.zero) & paragraph.size;
}

final _images = find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('image:'),
);

void main() {
  testWidgets('without a builder, an image is a text placeholder',
      (tester) async {
    await tester.pumpWidget(_harness('See ![a cat](cat.png) here.'));
    expect(_images, findsNothing);
    expect(
        _rectOfText(tester, 'See [image: a cat] here.').height, lessThan(40));
  });

  testWidgets('an image alone in its paragraph is a block', (tester) async {
    final recorder = _Recorder();
    await tester.pumpWidget(
      _harness('![a cat](cat.png "Title")\n\nAFTER',
          imageBuilder: recorder.build),
    );
    expect(recorder.seen, hasLength(1));
    final data = recorder.seen.single;
    expect(data.isBlock, isTrue);
    expect(data.url, 'cat.png');
    expect(data.alt, 'a cat');
    expect(data.title, 'Title');

    final image = tester.getRect(_images.first);
    expect(image.size, const Size(50, 200));
    // Not inside a paragraph: the image is its own block.
    expect(
      find.ancestor(of: _images, matching: find.byType(ps.RichText)),
      findsNothing,
    );
    expect(
        _rectOfText(tester, 'AFTER').top, greaterThanOrEqualTo(image.bottom));
  });

  testWidgets('images on their own lines in one paragraph are one block',
      (tester) async {
    final recorder = _Recorder();
    await tester.pumpWidget(_harness(
      '![a](a.png)\n![b](b.png)  \n![c](c.png)',
      imageBuilder: recorder.build,
    ));
    expect(recorder.seen.map((d) => d.isBlock), [true, true, true]);
    expect(_images, findsNWidgets(3));
  });

  testWidgets('an image in a line of text makes that line taller',
      (tester) async {
    final recorder = _Recorder();
    await tester.pumpWidget(_harness(
      'Before ![a cat](cat.png) after.\n\nAFTER',
      imageBuilder: recorder.build,
    ));
    expect(recorder.seen.single.isBlock, isFalse);
    final paragraph = _rectOfText(tester, 'Before');
    expect(paragraph.height, greaterThanOrEqualTo(200));
    final image = tester.getRect(_images.first);
    expect(image.bottom, lessThanOrEqualTo(paragraph.bottom));
    expect(
        _rectOfText(tester, 'AFTER').top, greaterThanOrEqualTo(image.bottom));
  });

  testWidgets('text lines next to an inline image keep one line height',
      (tester) async {
    final recorder = _Recorder();
    await tester.pumpWidget(
        _harness('Line one\nLine two', imageBuilder: recorder.build));
    final oneLine = _rectOfText(tester, 'Line one').height / 2;

    await tester.pumpWidget(_harness(
      'Line one ![a](a.png)\nLine two',
      imageBuilder: recorder.build,
    ));
    final withImage = _rectOfText(tester, 'Line one').height;
    // The image's line is the image's height, and the text line keeps about
    // one line height. Without a forced strut, the font's own metrics can
    // add a few pixels.
    expect(withImage, closeTo(200 + oneLine, 4));
  });

  testWidgets('a paragraph without an image keeps the forced strut',
      (tester) async {
    await tester.pumpWidget(_harness(
      'Prose `code` prose',
      imageBuilder: _Recorder().build,
    ));
    final text = tester.widgetList<ps.RichText>(find.byType(ps.RichText)).first;
    expect(text.strutStyle?.forceStrutHeight, isTrue);
  });

  testWidgets('a null from the builder gives the placeholder', (tester) async {
    final recorder = _Recorder();
    await tester.pumpWidget(_harness(
      '![a](blocked:a.png)\n\nText ![b](blocked:b.png).',
      imageBuilder: recorder.build,
    ));
    expect(_images, findsNothing);
    expect(_rectOfText(tester, '[image: a]').height, lessThan(40));
    expect(_rectOfText(tester, 'Text [image: b].').height, lessThan(40));
  });

  testWidgets('one null in an image paragraph renders the paragraph as text',
      (tester) async {
    final recorder = _Recorder();
    await tester.pumpWidget(_harness(
      '![a](a.png) ![b](blocked:b.png)',
      imageBuilder: recorder.build,
    ));
    // The block attempt asks for both; the text fallback asks again.
    expect(_images, findsOneWidget);
    expect(
      find.ancestor(of: _images, matching: find.byType(ps.RichText)),
      findsOneWidget,
    );
    expect(_rectOfText(tester, '[image: b]').height, greaterThanOrEqualTo(200));
  });

  testWidgets('an image without a URL never reaches the builder',
      (tester) async {
    final recorder = _Recorder();
    await tester.pumpWidget(_harness('![a]()', imageBuilder: recorder.build));
    expect(recorder.seen, isEmpty);
    expect(_rectOfText(tester, '[image: a]').height, lessThan(40));
  });

  testWidgets('an image in a table cell makes its row taller', (tester) async {
    await tester.pumpWidget(_harness(
      '| A | B |\n|---|---|\n| ![a](a.png) | text |\n\nAFTER',
      imageBuilder: _Recorder().build,
    ));
    final image = tester.getRect(_images.first);
    expect(image.height, 200);
    expect(
        _rectOfText(tester, 'AFTER').top, greaterThanOrEqualTo(image.bottom));
  });

  testWidgets('renderImages without a builder still loads the network image',
      (tester) async {
    await tester.pumpWidget(
        _harness('![a](https://example.com/a.png)', renderImages: true));
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<NetworkImage>());
  });

  testWidgets('a builder replaces renderImages', (tester) async {
    await tester.pumpWidget(_harness(
      '![a](https://example.com/a.png)',
      renderImages: true,
      imageBuilder: _Recorder().build,
    ));
    expect(find.byType(Image), findsNothing);
    expect(_images, findsOneWidget);
  });

  test('the cache builds blocks again for a different builder', () {
    final snapshot = ParserController().parse('![a](a.png)');
    final theme = CmarkThemeData.fallback(ThemeData().textTheme);
    final cache = BlockRenderCache();
    final first = _Recorder();
    final second = _Recorder();
    const pipeline = RenderPipeline();
    pipeline.render(snapshot, theme, RenderOptions(imageBuilder: first.build),
        cache: cache);
    pipeline.render(snapshot, theme, RenderOptions(imageBuilder: first.build),
        cache: cache);
    pipeline.render(snapshot, theme, RenderOptions(imageBuilder: second.build),
        cache: cache);
    expect(first.seen, hasLength(1));
    expect(second.seen, hasLength(1));
  });

  testWidgets('select all and copy across a block image', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    await tester.pumpWidget(_harness(
      'Before\n\n![a cat](cat.png)\n\nAfter',
      imageBuilder: _Recorder().build,
      selectable: true,
    ));
    await tester.pumpAndSettle();
    final state = tester.state<region.SelectableRegionState>(
        find.byType(region.SelectableRegion));
    state.selectAll(SelectionChangedCause.keyboard);
    await tester.pump();
    state.copySelection(SelectionChangedCause.keyboard);
    await tester.pump();
    // An image has no text, so copy skips it.
    expect(copied, 'Before\n\nAfter');
  });
}
