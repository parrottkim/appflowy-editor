import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:markdown/markdown.dart' as md;

enum MarkdownListType {
  ordered,
  unordered,
  unknown,
}

List<Node> parseElementChildren(
  List<md.Node>? elementChildren,
  List<CustomMarkdownParser> parsers, {
  MarkdownListType listType = MarkdownListType.unknown,
  // in case of ordered list, the start number of the list items may not start from 1
  int? startNumber,
}) {
  final List<Node> children = [];

  if (elementChildren == null || elementChildren.isEmpty) {
    return children;
  }

  for (final child in elementChildren) {
    for (final parser in parsers) {
      final nodes = parser.transform(
        child,
        parsers,
        listType: listType,
        startNumber: startNumber,
      );

      if (nodes.isNotEmpty) {
        children.addAll(nodes);
        break;
      }
    }
  }

  return children;
}

Delta markdownBlockText(
  List<md.Node> nodes, {
  bool afterBlock = false,
  bool beforeBlock = false,
}) {
  final delta = DeltaMarkdownDecoder().convertNodes(nodes);
  if (!afterBlock && !beforeBlock) return delta;
  final text = delta.toPlainText();
  final start =
      afterBlock ? (RegExp(r'^[ \t]*\n').firstMatch(text)?.end ?? 0) : 0;
  final end = beforeBlock ? text.trimRight().length : text.length;
  return start < end ? delta.slice(start, end) : Delta();
}

/// Separates the opening text of a list item or quote from nested blocks.
(Delta, List<Node>) parseMarkdownContainer(
  List<md.Node> elements,
  List<CustomMarkdownParser> parsers,
) {
  final children = <Node>[];
  final pending = <md.Node>[];
  Delta? leadingText;

  void flush({bool beforeBlock = false}) {
    final delta = markdownBlockText(
      pending,
      afterBlock: leadingText != null,
      beforeBlock: beforeBlock,
    );
    if (leadingText == null) {
      leadingText = delta;
    } else if (delta.isNotEmpty) {
      children.add(paragraphNode(delta: delta));
    }
    pending.clear();
  }

  for (final element in elements.expand(_expandParagraphWithImage)) {
    final tag = element is md.Element ? element.tag : null;
    if (const {'pre', 'ol', 'ul', 'blockquote', 'img'}.contains(tag)) {
      final blocks = parseElementChildren([element], parsers);
      if (blocks.isNotEmpty) {
        flush(beforeBlock: true);
        children.addAll(blocks);
        continue;
      }
    }
    pending.add(element);
  }
  flush();
  return (leadingText!, children);
}

Iterable<md.Node> _expandParagraphWithImage(md.Node node) {
  if (node is md.Element && node.tag == 'p') {
    final inlineNodes = node.children;
    if (inlineNodes != null &&
        inlineNodes.any((child) => child is md.Element && child.tag == 'img')) {
      return inlineNodes;
    }
  }
  return [node];
}
