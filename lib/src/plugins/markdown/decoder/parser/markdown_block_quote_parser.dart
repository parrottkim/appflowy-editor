import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:markdown/markdown.dart' as md;

class MarkdownBlockQuoteParserV2 extends CustomMarkdownParser {
  const MarkdownBlockQuoteParserV2();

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

    if (element.tag != 'blockquote') {
      return [];
    }

    final (delta, children) = parseMarkdownContainer(
      element.children ?? const [],
      parsers,
    );
    return [quoteNode(delta: delta, children: children)];
  }
}
