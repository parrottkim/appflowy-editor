import 'package:markdown/markdown.dart' as md;

final _tabIndent = RegExp(r'^ {0,3}\t');

/// Recovers tabs written by older paragraph encoders. Standard Markdown code
/// blocks discard the leading indentation before the editor sees the text.
class TabIndentedCodeSyntax extends md.CodeBlockSyntax {
  const TabIndentedCodeSyntax();

  @override
  bool canParse(md.BlockParser parser) =>
      parser.parentSyntax == null &&
      !parser.current.isBlankLine &&
      _tabIndent.hasMatch(parser.current.content);

  @override
  md.Node parse(md.BlockParser parser) => md.Element('p', [
        md.UnparsedContent(
          parseChildLines(parser).map((line) => line.content).join('\n'),
        ),
      ]);

  @override
  List<md.Line> parseChildLines(md.BlockParser parser) {
    final dedentedLines = super.parseChildLines(parser);
    parser.retreatBy(dedentedLines.length);

    return [
      for (final dedentedLine in dedentedLines) _readLine(parser, dedentedLine),
    ];
  }

  md.Line _readLine(md.BlockParser parser, md.Line dedentedLine) {
    final original = parser.current;
    parser.advance();
    return _tabIndent.hasMatch(original.content) ? original : dedentedLine;
  }
}
