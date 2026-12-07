import 'package:appflowy_editor/appflowy_editor.dart';

class QuoteNodeParser extends NodeParser {
  const QuoteNodeParser();

  @override
  String get id => QuoteBlockKeys.type;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) {
    final delta = node.delta ?? Delta()
      ..insert('');
    final children = encoder?.convertNodes(node.children) ?? '';
    final text = DeltaMarkdownEncoder().convert(delta);
    final content = [
      if (text.isNotEmpty) text,
      if (children.isNotEmpty)
        children.endsWith('\n')
            ? children.substring(0, children.length - 1)
            : children,
    ].join('\n');
    return '${content.split('\n').map((line) => '> $line').join('\n')}\n';
  }
}
