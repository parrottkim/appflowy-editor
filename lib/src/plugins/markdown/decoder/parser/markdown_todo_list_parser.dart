import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:markdown/markdown.dart' as md;

class MarkdownTodoListParserV2 extends CustomMarkdownParser {
  const MarkdownTodoListParserV2();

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
        element.attributes['class'] != 'task-list-item') {
      return [];
    }

    final ec = element.children;
    if (ec == null || ec.isEmpty) {
      return [];
    }

    // The first child is the task checkbox.
    final checked = (ec.first as md.Element).attributes['checked'] == 'true';
    final (delta, children) = parseMarkdownContainer(ec.sublist(1), parsers);
    return [todoListNode(checked: checked, delta: delta, children: children)];
  }
}
