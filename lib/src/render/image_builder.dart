import 'package:cmark_gfm_dart/cmark_gfm_dart.dart';
import 'package:flutter/widgets.dart';

/// Builds the widget for a Markdown image.
///
/// Return null to show the text placeholder `[image: alt]` instead. Return
/// null for every URL the app must not load: the Markdown can come from a
/// model or another untrusted source.
///
/// The cache keeps a block's widgets while the builder is the same object.
/// Pass a top-level or static function, not a new closure on each build.
typedef CmarkImageBuilder = Widget? Function(CmarkImageData image);

/// A Markdown image, for a [CmarkImageBuilder].
@immutable
class CmarkImageData {
  const CmarkImageData({
    required this.node,
    required this.url,
    required this.alt,
    required this.title,
    required this.isBlock,
    required this.textStyle,
  });

  /// Reads the image node [node].
  factory CmarkImageData.fromNode(
    CmarkNode node, {
    required bool isBlock,
    required TextStyle textStyle,
  }) {
    final title = node.linkData.title;
    return CmarkImageData(
      node: node,
      url: node.linkData.url,
      alt: _plainText(node),
      title: title.isEmpty ? null : title,
      isBlock: isBlock,
      textStyle: textStyle,
    );
  }

  /// The image node.
  final CmarkNode node;

  /// The image URL, as written in the Markdown. Never empty: an image
  /// without a URL always gets the placeholder.
  final String url;

  /// The alt text. Can be empty.
  final String alt;

  /// The image title, or null if there is none.
  final String? title;

  /// Whether the image is drawn as a block. An image is a block when its
  /// paragraph holds only images, spaces and line breaks. It then gets the
  /// full width of the column.
  ///
  /// Otherwise the image is in a line of text. That line grows to the
  /// image's height; give the image a size that suits a line of text.
  final bool isBlock;

  /// The text style around the image, for an error or alt-text fallback.
  final TextStyle textStyle;

  /// The text for a fallback: the alt text, or the URL if there is none.
  String get label => alt.isNotEmpty ? alt : url;
}

/// Loads every image with [Image.network]. This is what `renderImages: true`
/// does without a builder. It loads any URL in the Markdown.
Widget? cmarkNetworkImageBuilder(CmarkImageData image) {
  return Image.network(
    image.url,
    semanticLabel: image.alt,
    errorBuilder: (context, error, stackTrace) =>
        Text(image.label, style: image.textStyle),
  );
}

/// Marks an image in a line of text, so the paragraph knows that a line can
/// be taller than its strut. See [containsInlineImage].
class CmarkInlineImage extends StatelessWidget {
  const CmarkInlineImage({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// Whether [span] contains an image built by a [CmarkImageBuilder].
///
/// Paragraphs force their strut height so lines with inline code line up
/// with prose lines. A forced strut also caps each line at one text line,
/// and a taller image would paint over the next block. A paragraph with an
/// image uses the strut as a minimum instead.
bool containsInlineImage(InlineSpan span) {
  var found = false;
  span.visitChildren((child) {
    if (child is WidgetSpan && child.child is CmarkInlineImage) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

String _plainText(CmarkNode node) {
  final buffer = StringBuffer();
  void visit(CmarkNode parent) {
    var child = parent.firstChild;
    while (child != null) {
      if (child.type == CmarkNodeType.text ||
          child.type == CmarkNodeType.code) {
        buffer.write(child.content.toString());
      } else {
        visit(child);
      }
      child = child.next;
    }
  }

  visit(node);
  return buffer.toString();
}
