import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:html/dom.dart' as dom;

class HTMLCodeBlockNodeParser extends HTMLNodeParser {
  const HTMLCodeBlockNodeParser();

  @override
  String get id => CodeBlockKeys.type;

  @override
  String transformNodeToHTMLString(
    Node node, {
    required List<HTMLNodeParser> encodeParsers,
  }) =>
      transformNodeToDomNodes(node, encodeParsers: encodeParsers)
          .map(stringify)
          .join();

  @override
  List<dom.Node> transformNodeToDomNodes(
    Node node, {
    required List<HTMLNodeParser> encodeParsers,
  }) {
    final code = dom.Element.tag(HTMLTags.code)
      ..text = node.delta?.toPlainText() ?? '';
    final language = node.attributes[CodeBlockKeys.language] as String?;
    if (language != null) {
      code.attributes['class'] = 'language-$language';
    }
    return [dom.Element.tag(HTMLTags.pre)..append(code)];
  }
}
