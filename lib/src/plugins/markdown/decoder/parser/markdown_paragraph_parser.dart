import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:markdown/markdown.dart' as md;

class MarkdownParagraphParserV2 extends CustomMarkdownParser {
  const MarkdownParagraphParserV2();

  @override
  List<Node> transform(
    md.Node element,
    List<CustomMarkdownParser> parsers, {
    MarkdownListType listType = MarkdownListType.unknown,
    int? startNumber,
  }) {
    if (element is! md.Element) {
      return [];
    }

    if (element.tag != 'p') {
      return [];
    }

    final children = element.children;
    if (children == null || children.isEmpty) {
      return [paragraphNode()];
    }

    final blocks = <Node>[];
    final inlineNodes = <md.Node>[];
    var afterImage = false;
    void flush({bool beforeImage = false}) {
      if (inlineNodes.isEmpty) return;
      final delta = markdownBlockText(
        inlineNodes,
        afterBlock: afterImage,
        beforeBlock: beforeImage,
      );
      if (delta.isNotEmpty) blocks.add(paragraphNode(delta: delta));
      inlineNodes.clear();
      afterImage = false;
    }

    for (final child in children) {
      if (child is md.Element && child.tag == 'img') {
        flush(beforeImage: true);
        blocks.addAll(parseElementChildren([child], parsers));
        afterImage = true;
      } else if (child is md.Element && child.tag == 'br') {
        flush();
      } else {
        inlineNodes.add(child);
      }
    }
    flush();
    return blocks;
  }
}
