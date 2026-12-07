import 'package:appflowy_editor/appflowy_editor.dart';

class CodeBlockNodeParser extends NodeParser {
  const CodeBlockNodeParser();

  @override
  String get id => CodeBlockKeys.type;

  @override
  String transform(Node node, DocumentMarkdownEncoder? encoder) {
    assert(node.type == CodeBlockKeys.type);

    final text = node.delta?.toPlainText() ?? '';
    final language = node.attributes[CodeBlockKeys.language] as String? ?? '';
    final marker = language.contains('`') ? '~' : '`';
    var fenceLength = 3;
    for (final match in RegExp('$marker+').allMatches(text)) {
      final runLength = match.end - match.start;
      if (runLength >= fenceLength) {
        fenceLength = runLength + 1;
      }
    }
    final fence = marker * fenceLength;
    final result = '$fence$language\n$text\n$fence';
    final suffix = node.next == null ? '' : '\n';

    return '$result$suffix';
  }
}
