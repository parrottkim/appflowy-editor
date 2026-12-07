import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:markdown/markdown.dart' as md;

class MarkdownCodeBlockParserV2 extends CustomMarkdownParser {
  const MarkdownCodeBlockParserV2();

  @override
  List<Node> transform(
    md.Node element,
    List<CustomMarkdownParser> parsers, {
    MarkdownListType listType = MarkdownListType.unknown,
    int? startNumber,
  }) {
    if (element is! md.Element || element.tag != 'pre') {
      return [];
    }

    final code = element.children?.singleOrNull;
    if (code is! md.Element || code.tag != 'code') {
      return [];
    }
    const languagePrefix = 'language-';
    final className = code.attributes['class'];
    final language = className?.startsWith(languagePrefix) == true
        ? className!.substring(languagePrefix.length)
        : null;
    final text = code.textContent;
    // The Markdown AST appends one line ending to the code content.
    return [
      codeBlockNode(
        text: text.endsWith('\n') ? text.substring(0, text.length - 1) : text,
        language: language,
      ),
    ];
  }
}
