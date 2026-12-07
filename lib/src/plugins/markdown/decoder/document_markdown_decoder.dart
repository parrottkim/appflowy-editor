import 'dart:convert';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:appflowy_editor/src/plugins/markdown/decoder/custom_syntaxes/underline_syntax.dart';
import 'package:collection/collection.dart';
import 'package:markdown/markdown.dart' as md;

import 'custom_syntaxes/formula_syntax.dart';
import 'custom_syntaxes/tab_indented_code_syntax.dart';

const _emptyParagraphMarker = '\u{E000}appflowy-empty-paragraph\u{E001}';
final _codeFence = RegExp(
  r'^[ \t]*(?:(?:>[ \t]*|(?:[-*+]|\d{1,9}[.)])[ \t]+))*(`{3,}|~{3,})(.*)$',
);
final _indentedCode = RegExp(r'^(?: {4}| {0,3}\t)');

class DocumentMarkdownDecoder extends Converter<String, Document> {
  DocumentMarkdownDecoder({
    this.markdownElementParsers = const [],
    this.inlineSyntaxes = const [],
  });

  final List<CustomMarkdownParser> markdownElementParsers;
  final List<md.InlineSyntax> inlineSyntaxes;

  @override
  Document convert(String input) {
    final lines = input.replaceAll('\r\n', '\n').split('\n');
    final fencedLines = _findFencedLines(lines);
    _replaceEmptyLinesWithParagraphs(lines, fencedLines);
    final List<md.Node> mdNodes = md.Document(
      extensionSet: md.ExtensionSet.gitHubFlavored,
      blockSyntaxes: const [TabIndentedCodeSyntax()],
      inlineSyntaxes: [
        ...inlineSyntaxes,
        FormulaInlineSyntax(),
        UnderlineInlineSyntax(),
      ],
      encodeHtml: false,
    ).parse(lines.join('\n'));

    final document = Document.blank();
    final nodes = mdNodes
        .map((e) => _parseNode(e))
        .nonNulls
        .flattened
        .toList(growable: false); // avoid lazy evaluation
    if (nodes.isNotEmpty) {
      document.insert([0], nodes);
    }

    if (document.last?.type == ImageBlockKeys.type) {
      final trailingParagraph = paragraphNode()
        ..extraInfos = {'markdownTrailingImageParagraph': true};
      document.insert([document.root.children.length], [trailingParagraph]);
    }

    return document;
  }

  // handle node itself and its children
  List<Node> _parseNode(md.Node mdNode) {
    if (mdNode.textContent == _emptyParagraphMarker) {
      return [paragraphNode()];
    }

    List<Node> nodes = [];

    for (final parser in markdownElementParsers) {
      nodes = parser.transform(
        mdNode,
        markdownElementParsers,
      );

      if (nodes.isNotEmpty) {
        break;
      }
    }

    if (nodes.isEmpty) {
      AppFlowyEditorLog.editor.debug(
        'empty result from node: $mdNode, text: ${mdNode.textContent}',
      );
    }

    return nodes;
  }

  List<bool> _findFencedLines(List<String> lines) {
    final result = List.filled(lines.length, false);
    String? openFence;
    for (var index = 0; index < lines.length; index++) {
      final match = _codeFence.firstMatch(lines[index]);
      if (openFence != null) {
        result[index] = true;
        if (match != null &&
            match.group(1)!.startsWith(openFence) &&
            match.group(2)!.trim().isEmpty) {
          openFence = null;
        }
      } else if (match != null) {
        final fence = match.group(1)!;
        if (!fence.startsWith('`') || !match.group(2)!.contains('`')) {
          result[index] = true;
          openFence = fence;
        }
      }
    }
    return result;
  }

  void _replaceEmptyLinesWithParagraphs(
    List<String> lines,
    List<bool> fencedLines,
  ) {
    final firstContentIndex =
        lines.indexWhere((line) => line.trim().isNotEmpty);
    final lastContentIndex =
        lines.lastIndexWhere((line) => line.trim().isNotEmpty);
    for (var index = firstContentIndex + 1; index < lastContentIndex; index++) {
      if (fencedLines[index] || lines[index].trim().isNotEmpty) {
        continue;
      }

      final previousContentIndex = lines.lastIndexWhere(
        (line) => line.trim().isNotEmpty,
        index - 1,
      );
      final nextContentIndex = lines.indexWhere(
        (line) => line.trim().isNotEmpty,
        index + 1,
      );

      if (previousContentIndex >= 0 &&
          nextContentIndex >= 0 &&
          _indentedCode.hasMatch(lines[previousContentIndex]) &&
          _indentedCode.hasMatch(lines[nextContentIndex])) {
        continue;
      }

      lines[index] = '\n$_emptyParagraphMarker\n';
    }
  }
}
