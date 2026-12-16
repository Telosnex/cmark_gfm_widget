import 'package:cmark_gfm_dart/cmark_gfm_dart.dart';
import 'package:flutter/widgets.dart';

import '../theme/cmark_theme.dart';

/// Configuration options for rendering tables.
class TableRenderOptions {
  const TableRenderOptions({
    this.defaultColumnWidth,
    this.columnWidths,
    this.wrapper,
  });

  /// Overrides the table's [Table.defaultColumnWidth].
  final TableColumnWidth? defaultColumnWidth;

  /// Overrides [Table.columnWidths].
  final Map<int, TableColumnWidth>? columnWidths;

  /// Optional wrapper invoked with the built table widget and metadata.
  final TableWrapperBuilder? wrapper;
}

/// Contextual information provided to [TableWrapperBuilder].
class TableWrapperContext {
  const TableWrapperContext({
    required this.theme,
    required this.selectable,
    required this.textScaleFactor,
  });

  final CmarkThemeData theme;
  final bool selectable;
  final double textScaleFactor;
}

/// Metadata describing the table contents.
class TableRenderMetadata {
  TableRenderMetadata({
    required this.node,
    required this.alignments,
    required this.header,
    required this.rows,
    this.markdownHeader,
    this.markdownRows = const [],
  });

  /// The original table node.
  final CmarkNode node;

  /// Column alignments as declared in the Markdown document.
  final List<CmarkTableAlign> alignments;

  /// Header row cell text, if present.
  ///
  /// Each cell is plain text: links keep only their text, and emphasis and
  /// code spans lose their markers. Use [markdownHeader] to keep them.
  final List<String>? header;

  /// Data rows (excluding the header), as plain text like [header].
  final List<List<String>> rows;

  /// All rows, including the header when available.
  List<List<String>> get rowsIncludingHeader =>
      header == null ? rows : [header!, ...rows];

  /// Header row cells as Markdown source, if present. Null exactly when
  /// [header] is null. That includes a header whose cells are all empty,
  /// which the table does not show. A GFM table needs a header row, so
  /// write an empty one in that case.
  ///
  /// Each cell is [CmarkNode.tableCellMarkdown]: the source as written, with
  /// `|` escaped as `\|`. Write it between the pipes of a table row as it
  /// is. Do not escape it again.
  final List<String>? markdownHeader;

  /// Data rows (excluding the header) as Markdown source, like
  /// [markdownHeader]. Same shape as [rows].
  final List<List<String>> markdownRows;

  /// All Markdown rows, including the header when available. Same shape as
  /// [rowsIncludingHeader].
  List<List<String>> get markdownRowsIncludingHeader => markdownHeader == null
      ? markdownRows
      : [markdownHeader!, ...markdownRows];
}

/// Signature used to wrap rendered tables with additional UI.
typedef TableWrapperBuilder = Widget Function(
  Widget table,
  TableRenderMetadata metadata,
  TableWrapperContext context,
);
