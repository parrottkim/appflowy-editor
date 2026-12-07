import 'dart:convert';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:collection/collection.dart';

class DocumentMarkdownEncoder extends Converter<Document, String> {
  DocumentMarkdownEncoder({
    this.parsers = const [],
    this.lineBreak = '',
  });

  final List<NodeParser> parsers;
  final String lineBreak;

  @override
  String convert(Document input) {
    final buffer = StringBuffer();
    for (final node in input.root.children) {
      final NodeParser? parser = parsers.firstWhereOrNull(
        (element) => element.id == node.type,
      );
      if (parser != null) {
        buffer.write(parser.transform(node, this));
        if (lineBreak.isNotEmpty && node.id != input.root.children.last.id) {
          buffer.write(lineBreak);
        }
      }
    }

    return buffer.toString();
  }

  String convertNodes(
    List<Node> nodes, {
    bool withIndent = false,
    int? listMarkerWidth,
  }) {
    final result = convert(
      Document(root: pageNode(children: nodes.map((n) => n.deepCopy()))),
    );
    if (result.isNotEmpty && withIndent) {
      final hasCode = nodes.any(_containsCode);
      final indent = listMarkerWidth != null && (hasCode || listMarkerWidth > 4)
          ? ' ' * listMarkerWidth
          : '\t';
      final body = result.endsWith('\n')
          ? result.substring(0, result.length - 1)
          : result;
      final lines = body.split('\n').map((line) {
        // Markdown list parsing retains blank lines without removing the
        // list indent. Preserve the original whitespace of those lines.
        if (line.isEmpty || (hasCode && line.trim().isEmpty)) return line;
        return '$indent$line';
      });
      return '${lines.join('\n')}\n';
    }

    return result;
  }

  bool _containsCode(Node node) =>
      node.type == CodeBlockKeys.type || node.children.any(_containsCode);
}
