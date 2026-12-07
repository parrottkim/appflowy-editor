import 'package:appflowy_editor/appflowy_editor.dart';

final _leadingTabIndent = RegExp(r'^[ \t]*\t[ \t]*', multiLine: true);

class TextNodeParser extends NodeParser {
  const TextNodeParser();

  @override
  String get id => ParagraphBlockKeys.type;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) {
    final delta = node.delta ?? Delta()
      ..insert('');
    final children = encoder?.convertNodes(node.children, withIndent: true);
    // A raw leading tab would be parsed as Markdown code indentation.
    String markdown = DeltaMarkdownEncoder().convert(delta).replaceAllMapped(
          _leadingTabIndent,
          (match) =>
              match[0]!.replaceAll('\t', '&#x9;').replaceAll(' ', '&#32;'),
        );
    if (markdown.isEmpty && children == null) {
      return '';
    } else if (node
            .findParent((element) => element.type == TableBlockKeys.type) ==
        null) {
      markdown += '\n';
    }
    if (children != null && children.isNotEmpty) {
      markdown += children;
    }

    return markdown;
  }
}
