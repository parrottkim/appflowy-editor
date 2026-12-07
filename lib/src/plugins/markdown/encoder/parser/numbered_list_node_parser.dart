import 'package:appflowy_editor/appflowy_editor.dart';

class NumberedListNodeParser extends NodeParser {
  const NumberedListNodeParser();

  @override
  String get id => NumberedListBlockKeys.type;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) {
    final delta = node.delta ?? Delta()
      ..insert('');
    final number = node.attributes[NumberedListBlockKeys.number] ?? '1';
    final marker = '$number. ';
    final children = encoder?.convertNodes(
      node.children,
      withIndent: true,
      listMarkerWidth: marker.length,
    );
    String markdown = '$marker${DeltaMarkdownEncoder().convert(delta)}\n';
    if (children != null && children.isNotEmpty) {
      markdown += children;
    }

    return markdown;
  }
}
