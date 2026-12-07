import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:markdown/markdown.dart' as md;

class MarkdownUnorderedListItemParserV2 extends CustomMarkdownParser {
  const MarkdownUnorderedListItemParserV2();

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

    if (element.tag != 'li' ||
        element.attributes.isNotEmpty ||
        listType != MarkdownListType.unordered) {
      return [];
    }

    final (delta, children) = parseMarkdownContainer(
      element.children ?? const [],
      parsers,
    );
    return [bulletedListNode(delta: delta, children: children)];
  }
}
