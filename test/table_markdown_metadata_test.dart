import 'package:cmark_gfm_dart/cmark_gfm_dart.dart';
import 'package:cmark_gfm_widget/cmark_gfm_widget.dart';
import 'package:cmark_gfm_widget/src/render/block_renderers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pixel_snap_fork/material.dart';

/// Renders [markdown] and returns the metadata of each table, in order.
Future<List<TableRenderMetadata>> _tables(
  WidgetTester tester,
  String markdown,
) async {
  final found = <TableRenderMetadata>[];
  final theme = CmarkThemeData.fallback(ThemeData().textTheme);
  final context = BlockRenderContext(
    theme: theme,
    inlineContext: InlineRenderContext(theme: theme, textScaleFactor: 1.0),
    selectable: false,
    textScaleFactor: 1.0,
    renderFootnoteDefinitions: false,
    tableOptions: TableRenderOptions(
      wrapper: (table, metadata, context) {
        found.add(metadata);
        return table;
      },
    ),
    codeBlockWrapper: null,
    mathBlockBuilder: null,
  );
  final blocks = renderDocumentBlocks(
    ParserController().parse(markdown),
    const [],
    context,
  );
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Column(children: [for (final b in blocks) b.widget]),
        ),
      ),
    ),
  );
  expect(tester.takeException(), isNull);
  return found;
}

void main() {
  testWidgets('Markdown rows keep links and formatting; text rows do not', (
    tester,
  ) async {
    final tables = await _tables(
      tester,
      '| Component | Price |\n'
      '|:---|---:|\n'
      '| [Card](https://example.com/card "Buy") | \$1,799.99 |\n'
      '| **Total** | `a \\| b` |\n',
    );
    final metadata = tables.single;

    expect(metadata.markdownRowsIncludingHeader, [
      ['Component', 'Price'],
      ['[Card](https://example.com/card "Buy")', r'$1,799.99'],
      ['**Total**', r'`a \| b`'],
    ]);
    expect(metadata.rowsIncludingHeader, [
      ['Component', 'Price'],
      ['Card', r'$1,799.99'],
      ['Total', 'a | b'],
    ]);
  });

  testWidgets('a table of the Markdown rows parses to the same table', (
    tester,
  ) async {
    const markdown = '| a | b |\n'
        '|---|---|\n'
        r'| \\\| *em* ~~s~~ | [l\|m](https://e.com/p) |'
        '\n'
        '| https://auto.link | ![i](i.png) <b>x</b> |\n';
    final metadata = (await _tables(tester, markdown)).single;

    final rows = metadata.markdownRowsIncludingHeader;
    final rebuilt = StringBuffer()
      ..writeln('| ${rows.first.join(' | ')} |')
      ..writeln('|---|---|');
    for (final row in rows.skip(1)) {
      rebuilt.writeln('| ${row.join(' | ')} |');
    }
    String html(String source) =>
        HtmlRenderer().render((CmarkParser()..feed(source)).finish());
    expect(html(rebuilt.toString()), html(markdown));
  });

  testWidgets('a hidden empty header has no Markdown header', (tester) async {
    final metadata =
        (await _tables(tester, '|  |  |\n|---|---|\n| [x](u) | y |\n')).single;

    expect(metadata.header, isNull);
    expect(metadata.markdownHeader, isNull);
    expect(metadata.markdownRowsIncludingHeader, [
      ['[x](u)', 'y'],
    ]);
  });

  testWidgets('Markdown rows have the shape of the text rows', (tester) async {
    final metadata = (await _tables(
      tester,
      '| a | b | c |\n|---|---|---|\n| [x](u) |\n| 1 | 2 | 3 | 4 |\n',
    ))
        .single;

    expect(metadata.markdownRows, [
      ['[x](u)', '', ''],
      ['1', '2', '3'],
    ]);
    expect(
      metadata.markdownRows.map((row) => row.length),
      metadata.rows.map((row) => row.length),
    );
  });
}
