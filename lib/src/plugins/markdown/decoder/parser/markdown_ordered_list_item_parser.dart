import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:markdown/markdown.dart' as md;

class MarkdownOrderedListItemParserV2 extends CustomMarkdownParser {
  const MarkdownOrderedListItemParserV2();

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
        listType != MarkdownListType.ordered) {
      return [];
    }

    final (delta, children) = parseMarkdownContainer(
      element.children ?? const [],
      parsers,
    );
    return [
      numberedListNode(number: startNumber, delta: delta, children: children),
    ];
  }
}
