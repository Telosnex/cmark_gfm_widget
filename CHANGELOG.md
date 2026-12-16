## 1.3.0

- `TableRenderMetadata.markdownHeader`, `markdownRows` and
  `markdownRowsIncludingHeader` give each cell as its Markdown source, so a
  table wrapper can copy a table as Markdown with its links and formatting.
  `header` and `rows` are still plain text. Requires cmark_gfm_dart 1.1.0.

## 1.2.2

- A code block in a list item that is kept alive out of view no longer
  takes a new selection. A list keeps an item with a selection alive when
  it scrolls away, and does not paint it. The block took the start of each
  later drag elsewhere, so the drag selected nothing, and the item stayed
  alive for the next drag too.

## 1.2.1

- Escape closes the context menu of a `SelectionArea` and keeps the
  selection. When no menu is open, Escape goes on to an enclosing handler,
  for example a dialog that closes on Escape.

## 1.2.0

- `imageBuilder` on `RenderOptions`, `CmarkMarkdownColumn` and
  `SelectableCmarkMarkdownColumn` builds the widget for each image. Return
  null for an image to show the `[image: alt]` placeholder, for example for
  a URL the app must not load. Images still show as text when there is no
  builder.
- An image alone in its paragraph (or several, with only spaces and line
  breaks between them) is a block at the column's width.
  `CmarkImageData.isBlock` tells the builder which kind it is building.
- An image in a line of text makes that line taller. Before, a paragraph
  kept every line at one text line, so a tall image painted over the next
  block. A paragraph or table cell with an image now uses its strut as a
  minimum line height; others keep the forced strut.
- `renderImages` is deprecated. It loads any URL in the Markdown. Pass
  `imageBuilder: cmarkNetworkImageBuilder` for the same behavior. When both
  are set, the builder is used.
- The docs for `renderImages` said it defaulted to true. It defaults to
  false.

## 1.1.2

- A right click inside a selection keeps the selection on macOS and iOS.
  Before, a right click in a code block or on inline math changed the
  selection to the word under the pointer, so Copy in the context menu
  copied only that word.

## 1.1.1

- Tables are a `StableTable`, a `Table` that doesn't relayout when a rebuild
  keeps the same cells. Flutter's `Table` relayouts on every rebuild, and
  table layout measures every cell's width, so rebuilding a large table
  (to recolor it, for example) was slow. A cell that changes size still
  relayouts the table.
- A test that finds tables with `find.byType(Table)` now finds nothing. Use
  `find.byWidgetPredicate((w) => w is Table)`.

## 1.1.0

- A code block is one render object, `CodeBlockLines`. It lays out and
  paints only the lines on screen, so a large block opens and scrolls in
  about the same time as a small one. Streaming lays out only the changed
  lines. See `doc/ADR_001_CODE_BLOCK_RENDER_OBJECT.md`.
- Every code line has the same height: the code style's strut is forced.
  A line with an emoji is no longer taller.
- Selection and copy work as before. A code block is one selectable, and
  copy gives its text with its line breaks and empty lines.
- `MarkdownSourceAttachment.codeLine` is deprecated. Code blocks no longer
  set it.
- Code text is no longer in a `RichText` per line. A test that finds code
  text by `RichText` can find `CodeBlockLines` and read its `lines`.

## 1.0.3

- `<details>` sections, as on GitHub. The blocks between `<details>` and
  `</details>` show as one collapsible section with its `<summary>` text, at
  the top level and inside lists and block quotes. A section without its
  `</details>` yet runs to the end, so a section groups while it streams. The
  default widget is `CmarkDetails`; `RenderOptions.detailsBuilder` replaces
  it. The blocks in a section keep their cached widgets.
- While streaming, a last line that is a `<details>`, `<summary>` or
  `</details>` tag, or the start of one, is left out until its newline
  arrives, so the raw tag does not show for a few chunks.
- `BlockRenderCache` renders the last block once more when the document stops
  streaming or a block arrives after it.

## 1.0.2

- Up and Down move the caret in a text field inside a `SelectionArea`. Before,
  the region's override of the vertical caret action threw a type error, so
  the keys did nothing.

## 1.0.1

- Requires highlight_fork 1.1.0. Code blocks parse in about half the time.

## 1.0.0

- First stable release. Requires cmark_gfm_dart, highlight_fork, pixel_snap_fork and flutter_math_fork_fork 1.0.0.

## 0.4.2

- A sublist now sits right under its item's text in loose lists too, so it
  groups with its own item. In a loose list, text after a sublist and other
  blocks in an item keep `listItemBlockSpacing`; items keep
  `listItemSpacing`.

## 0.4.1

- Keep full-highlight dispatch failures asynchronous so fallback parsing never
  notifies listeners during a build.
- Make completion and disposal regression tests deterministic on web and native.

## 0.4.0

- Upgrade to highlight_fork 0.8.0 and the highlight.js 11 token API.
- Rehighlight completed fenced code blocks in full, replacing provisional streaming colours.
- Inherit parent styles for nested and dotted highlight scopes.
- Add a public `highlight.dart` library with scope-run helpers and full-highlight types.
- Add a full-highlight offload hook and configurable size threshold for large code blocks.

## 0.3.5

- Remove the gap between paragraph text and a sublist in tight list items,
  including after a colon. Loose lists and other block types keep their spacing.

## 0.3.4

- Add `CmarkThemeData.leadInSpacing`, the space between a lead-in and the
  block it introduces. A lead-in is a paragraph whose text ends with ":",
  such as "To install it, run:". The block is a list, code block, table or
  math block. Unset, the gap is the container's spacing, as before.
- Add `CmarkThemeData.isLeadIn` and `.hasNodeSpacing`.

## 0.3.3

- Add `CmarkThemeData.headingSpacingBefore` and `.headingSpacingAfter`.
  They set the space above and below a heading in every container, so a
  heading can group with the text after it. Between two headings, the
  larger applies. Unset, a heading gets its container's spacing, as before.
- Add `CmarkThemeData.spacingBetween`, the space between two sibling blocks.
- Add `CmarkBlockColumn.nodes`. With it, the column uses heading spacing.
  `CmarkMarkdownColumn` passes it.

## 0.3.2

- `CmarkBlockColumn` reveals blocks in reading order. When a chunk adds more
  than one block, a block starts to fade in when the blocks before it are
  revealed, so there is one reveal position, not one per block. A reveal
  that waits does not tick, and the work per frame does not change with the
  number of blocks.
- Add `CmarkRevealOrder`, and `CmarkStreamingReveal.order` and `.index`, for
  reading order in layouts other than `CmarkBlockColumn`.
- Fix: the first line of a list item no longer stays hidden while its marker
  fades in, then appears at once.
- Add `cmarkStreamingParseLength`, and `streaming` on
  `ParserController.parse` and `.parseChunks`. While a document streams,
  they leave out an unfinished last line of only `-` or `=`. Under a
  paragraph, that line makes the paragraph a heading for one chunk, though
  it is usually the start of a list item.

## 0.3.1

- Allow pixel_snap_fork 0.2.x as well as 0.1.x.

## 0.3.0

- Add `CmarkStreamingReveal`, which fades in the text that is added to a
  block while a document streams. Per animation frame it only paints. A
  chunk that ends in the middle of a word does not restart the fade of the
  word.
- Add `CmarkBlockColumn.reveal` (`CmarkRevealOptions`). It puts a reveal
  around each block while the document streams. A column that is first built
  while not streaming has no reveals.
- Add `CmarkRevealStyle`: `lines` fades characters in reading order; `whole`
  fades the block as one unit. `CmarkRevealStyle.forNode` gives `whole` for
  tables, rules, block math and custom blocks.
- Add `BlockRenderResult.node`, the top-level block that the result shows.
- `CmarkBlockColumn` is now a `StatefulWidget`.

## 0.2.0

- **Breaking:** `CmarkThemeData.blockSpacing` and
  `CmarkThemeData.listItemBlockSpacing` are now `double`, not `EdgeInsets`.
  The value is the vertical space between two sibling blocks.
- Fix: a block no longer adds space after itself. A single block, and the
  last block of a document, quote, list item or footnote, now ends at its
  content. The same applies to `listItemSpacing` in loose lists.
- Add `CmarkBlockColumn`. It lays out the blocks from `RenderPipeline.render`
  with `blockSpacing` between them. Use it in place of a plain `Column`.
- Hidden footnote definitions (`renderFootnoteDefinitions: false`) now give
  no block, so they add no spacing.

## 0.1.0

- First release on pub.dev: a Flutter renderer for GitHub Flavored
  Markdown, powered by cmark_gfm_dart.
