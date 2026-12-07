import 'dart:convert';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:markdown/markdown.dart' as md;

import '../../new/infra/testable_editor.dart';

void main() {
  group('document_markdown.dart tests', () {
    test('images survive tab-indented text and nested list items', () {
      const url = 'https://example.com/image.png';
      final inputs = [
        'first\n\tprevious ![]($url)\nlast\n',
        'first\n\n\t![]($url)\nlast\n',
        '* parent\n\t* child ![]($url)\n* next\n',
        '1. parent\n    1. child ![]($url)\n2. next\n',
      ];
      Iterable<String> images(Node root) sync* {
        for (final node in root.children) {
          if (node.type == ImageBlockKeys.type) {
            yield node.attributes[ImageBlockKeys.url] as String;
          }
          yield* images(node);
        }
      }

      for (final input in inputs) {
        final document = markdownToDocument(input);
        final restored = markdownToDocument(documentToMarkdown(document));
        addTearDown(document.dispose);
        addTearDown(restored.dispose);
        expect(images(document.root), [url], reason: input);
        expect(images(restored.root), [url], reason: input);
        if (input.startsWith('* parent') || input.startsWith('1. parent')) {
          final subitem = restored.root.children.first.children.first;
          expect(subitem.children.single.type, ImageBlockKeys.type);
        }
      }
    });

    test('code stays literal inside lists and quotes across saves', () {
      const code =
          '**literal**\n\n3. item\ntext![](https://example.com/image.png)';
      final inputs = [
        ('* Steps\n  ```text\n', '\n  ```\n* Next', '  '),
        ('100. Steps\n     ```text\n', '\n     ```\n101. Next', '     '),
        ('- [x] Steps\n  ```text\n', '\n  ```\n- [ ] Next', '  '),
        ('> Note\n> ```text\n', '\n> ```\n\nNext', '> '),
      ];
      for (final (opening, closing, indent) in inputs) {
        final body = code
            .split('\n')
            .map(
              (line) => line.isEmpty && indent != '> ' ? line : '$indent$line',
            )
            .join('\n');
        final input = '$opening$body$closing';
        final document = markdownToDocument(input);
        final restored = markdownToDocument(documentToMarkdown(document));
        addTearDown(document.dispose);
        addTearDown(restored.dispose);
        final nested = restored.root.children.first.children.single;
        expect(nested.type, CodeBlockKeys.type, reason: input);
        expect(nested.delta?.toPlainText(), code, reason: input);
        expect(nested.attributes[CodeBlockKeys.language], 'text');
        expect(restored.root.children.last.delta?.toPlainText(), 'Next');
      }
    });

    testWidgets('renders a code block nested inside a quote', (tester) async {
      final document =
          markdownToDocument('> Note\n> ```\n> quoted code\n> ```');
      final code = document.root.children.first.children.single;
      final editor = tester.editor..initializeWithDocument(document);
      await editor.startTesting();
      expect(find.byKey(code.key), findsOneWidget);
      await editor.dispose();
    });

    test('markdownToDocument()', () {
      final document = markdownToDocument(markdownDocument);
      final data = Map<String, Object>.from(json.decode(testDocument));

      expect(document.toJson(), data);
    });

    test('soft line break with two spaces', () {
      const markdown = 'first line  \nsecond line';
      final document = markdownToDocument(markdown);
      expect(document.root.children.length, 2);
      expect(document.root.children[0].delta?.toPlainText(), 'first line');
      expect(document.root.children[1].delta?.toPlainText(), 'second line');
    });

    test('restores a raw leading tab from legacy markdown', () {
      const markdown = 'first\n\n\tlast\n';
      final document = markdownToDocument(markdown);
      addTearDown(document.dispose);

      expect(document.root.children, hasLength(3));
      expect(document.root.children.last.delta?.toPlainText(), '\tlast');
      expect(documentToMarkdown(document), 'first\n\n&#x9;last\n');
    });

    test('preserves a legacy tab entity across markdown edit cycles', () {
      const markdown = 'first\n\n&#x9;last\n';
      final firstDocument = markdownToDocument(markdown);
      final firstEdit = documentToMarkdown(firstDocument);
      final secondDocument = markdownToDocument(firstEdit);
      addTearDown(firstDocument.dispose);
      addTearDown(secondDocument.dispose);

      expect(firstEdit, markdown);
      expect(documentToMarkdown(secondDocument), markdown);
      expect(secondDocument.root.children.last.delta?.toPlainText(), '\tlast');
    });

    test('preserves mixed indentation and inline formatting', () {
      const markdown = 'first\n\n&#32;&#x9;&#x9;&#32;**last**\tpart\n';
      final document = markdownToDocument(markdown);
      addTearDown(document.dispose);

      expect(
        document.root.children.last.delta?.toPlainText(),
        ' \t\t last\tpart',
      );
      expect(documentToMarkdown(document), markdown);
    });

    test('keeps code language, literal markdown and trailing whitespace', () {
      const markdown = 'first\n\n```markdown\n'
          'text![](https://example.com/image.png)\n'
          '**literal**  \n\n```\n\nlast\n';
      final document = markdownToDocument(markdown);
      addTearDown(document.dispose);
      final code = document.root.children[2];

      expect(code.type, CodeBlockKeys.type);
      expect(code.attributes[CodeBlockKeys.language], 'markdown');
      expect(
        code.delta?.toPlainText(),
        'text![](https://example.com/image.png)\n**literal**  \n',
      );
      final encoded = documentToMarkdown(document);
      expect(encoded, markdown);
      final restored = markdownToDocument(encoded);
      addTearDown(restored.dispose);
      expect(restored.toJson(), document.toJson());
    });

    test('serializes a code fence that cannot close inside the code', () {
      const markdown = '~~~\n```\n**literal**\n~~~';
      final document = markdownToDocument(markdown);
      addTearDown(document.dispose);
      final encoded = documentToMarkdown(document);
      expect(encoded, '````\n```\n**literal**\n````');
      final restored = markdownToDocument(encoded);
      addTearDown(restored.dispose);
      expect(restored.toJson(), document.toJson());
    });

    test('keeps four-space code blocks distinct from legacy tab paragraphs',
        () {
      final document = markdownToDocument('    **literal**\n');
      addTearDown(document.dispose);
      expect(document.root.children.single.type, CodeBlockKeys.type);
      expect(documentToMarkdown(document), '```\n**literal**\n```');
    });

    test('preserves empty paragraphs', () {
      const markdown = 'first\n\n# heading\n\nlast';
      final document = markdownToDocument(markdown);
      final nodes = document.root.children;

      expect(nodes.length, 5);
      expect(nodes[0].delta?.toPlainText(), 'first');
      expect(nodes[1].type, ParagraphBlockKeys.type);
      expect(nodes[1].delta?.isEmpty, isTrue);
      expect(nodes[2].type, HeadingBlockKeys.type);
      expect(nodes[3].type, ParagraphBlockKeys.type);
      expect(nodes[3].delta?.isEmpty, isTrue);
      expect(nodes[4].delta?.toPlainText(), 'last');
    });

    test('preserved empty paragraphs are stable after a markdown round trip',
        () {
      const markdown = 'first\n\n# heading\n\nlast';
      final document = markdownToDocument(markdown);
      final encoded = documentToMarkdown(document);
      final restored = markdownToDocument(encoded);

      expect(encoded, '$markdown\n');
      expect(restored.toJson(), document.toJson());
    });

    test('preserves consecutive empty paragraphs', () {
      const markdown = 'first\n\n\nlast';
      final document = markdownToDocument(markdown);
      final encoded = documentToMarkdown(document);
      final restored = markdownToDocument(encoded);

      expect(document.root.children, hasLength(4));
      expect(document.root.children[1].delta?.isEmpty, isTrue);
      expect(document.root.children[2].delta?.isEmpty, isTrue);
      expect(encoded, '$markdown\n');
      expect(restored.toJson(), document.toJson());
    });

    test('preserves empty paragraphs around headings and lists', () {
      const markdown = '''asdfasdf

# 안녕하세요

## 안녕하십니까 백과사전

음료수

- 일번
- 이번
- 삼번

테스트''';
      final document = markdownToDocument(markdown);
      final encoded = documentToMarkdown(document);
      final restored = markdownToDocument(encoded);

      expect(document.root.children, hasLength(13));
      expect(
        document.root.children
            .where(
              (node) =>
                  node.type == ParagraphBlockKeys.type &&
                  (node.delta?.isEmpty ?? false),
            )
            .length,
        5,
      );
      expect(
        encoded,
        '${markdown.replaceAll(RegExp('^- ', multiLine: true), '* ')}\n',
      );
      expect(restored.toJson(), document.toJson());
    });

    test('does not preserve empty lines inside fenced code blocks', () {
      const markdown = '```\nfirst\n\nlast\n```';
      final document = markdownToDocument(
        markdown,
        markdownParsers: const [_FencedCodeParser()],
      );

      expect(document.root.children, hasLength(1));
      expect(
        document.root.children.single.delta?.toPlainText(),
        'first\n\nlast',
      );
    });

    test('does not preserve empty lines inside indented code blocks', () {
      const markdown = '    first\n\n    last';
      final document = markdownToDocument(
        markdown,
        markdownParsers: const [_FencedCodeParser()],
      );

      expect(document.root.children, hasLength(1));
      expect(
        document.root.children.single.delta?.toPlainText(),
        'first\n\nlast',
      );
    });

    test('documentToMarkdown()', () {
      final document = markdownToDocument(markdownDocument);
      final markdown = documentToMarkdown(document);

      expect(markdown, markdownDocumentEncoded);
    });

    test('paragraph + image with single \n', () {
      const markdown = '''This is the first line
![image](https://example.com/image.png)''';
      final document = markdownToDocument(markdown);
      final nodes = document.root.children;
      expect(nodes.length, 3);
      expect(nodes[0].delta?.toPlainText(), 'This is the first line');
      expect(nodes[1].attributes['url'], 'https://example.com/image.png');
      expect(nodes[2].delta?.isEmpty, isTrue);
    });

    test('paragraph + image with double \n', () {
      const markdown = '''This is the first line

![image](https://example.com/image.png)''';
      final document = markdownToDocument(markdown);
      final nodes = document.root.children;
      expect(nodes.length, 4);
      expect(nodes[0].delta?.toPlainText(), 'This is the first line');
      expect(nodes[1].type, ParagraphBlockKeys.type);
      expect(nodes[1].delta?.isEmpty, isTrue);
      expect(nodes[2].attributes['url'], 'https://example.com/image.png');
      expect(nodes[3].delta?.isEmpty, isTrue);
    });

    test('paragraph + image without \n', () {
      const markdown =
          '''This is the first line![image](https://example.com/image.png)''';
      final document = markdownToDocument(markdown);
      final nodes = document.root.children;
      expect(nodes.length, 3);
      expect(nodes[0].delta?.toPlainText(), 'This is the first line');
      expect(nodes[1].attributes['url'], 'https://example.com/image.png');
      expect(nodes[2].delta?.isEmpty, isTrue);
    });

    test('adds a trailing paragraph when markdown ends with an image', () {
      const markdown = '![](https://example.com/image.png)';
      final document = markdownToDocument(markdown);
      final nodes = document.root.children;

      expect(nodes, hasLength(2));
      expect(nodes.first.type, ImageBlockKeys.type);
      expect(nodes.last.type, ParagraphBlockKeys.type);
      expect(nodes.last.delta?.isEmpty, isTrue);
    });

    test('restores one trailing paragraph after an image markdown round trip',
        () {
      const markdown = '![](https://example.com/image.png)';
      final encoded = documentToMarkdown(markdownToDocument(markdown));
      final restored = markdownToDocument(encoded);
      final nodes = restored.root.children;

      expect(encoded, '$markdown\n');
      expect(nodes, hasLength(2));
      expect(nodes.first.type, ImageBlockKeys.type);
      expect(nodes.last.type, ParagraphBlockKeys.type);
      expect(nodes.last.delta?.isEmpty, isTrue);
    });

    test('preserves an empty paragraph after an image on a markdown round trip',
        () {
      final document = Document(
        root: pageNode(
          children: [
            imageNode(url: 'https://example.com/image.png'),
            paragraphNode(),
            paragraphNode(text: 'after image'),
          ],
        ),
      );

      final restored = markdownToDocument(documentToMarkdown(document));
      final nodes = restored.root.children;

      expect(nodes, hasLength(3));
      expect(nodes[0].type, ImageBlockKeys.type);
      expect(nodes[1].type, ParagraphBlockKeys.type);
      expect(nodes[1].delta?.isEmpty, isTrue);
      expect(nodes[2].delta?.toPlainText(), 'after image');
    });

    test('preserves multiple images separated by paragraphs', () {
      const firstUrl =
          'https://dev.cdn.dan-tech.com/files/inline-images/report/317/2026/08/39e50e25-1b77-49dd-849d-46970abba9b7.png';
      const secondUrl =
          'https://dev.cdn.dan-tech.com/files/inline-images/report/317/2026/08/645016c2-caad-4703-bd64-f566067a3029.png';
      const markdown = '''first
![]($firstUrl)
middle
![]($secondUrl)''';

      final document = markdownToDocument(markdown);
      final imageUrls = document.root.children
          .where((node) => node.type == ImageBlockKeys.type)
          .map((node) => node.attributes[ImageBlockKeys.url])
          .toList();

      expect(imageUrls, [firstUrl, secondUrl]);
    });

    // Regression test for https://github.com/AppFlowy-IO/AppFlowy/issues/8486
    // documentToMarkdown() must not mutate the source document when processing
    // nested (indented) list items.
    test('documentToMarkdown does not orphan children of nested list items',
        () {
      final childNode = bulletedListNode(text: 'Child item');
      final parentNode = bulletedListNode(
        text: 'Parent item',
        children: [childNode],
      );
      final document = Document(root: pageNode(children: [parentNode]));

      // Verify initial structure: parent has 1 child.
      expect(document.root.children.length, 1);
      expect(document.root.children.first.children.length, 1);

      final markdown = documentToMarkdown(document);

      // The markdown output should be correct.
      expect(markdown, '* Parent item\n\t* Child item\n');

      // After conversion, the source document must be unchanged.
      // Before the fix, convertNodes() called pageNode(children: nodes) which
      // invoked unlink() on each child, removing them from their original parent.
      expect(
        document.root.children.first.children.length,
        1,
        reason:
            'documentToMarkdown() must not remove children from the source document',
      );
    });
  });
}

class _FencedCodeParser extends CustomMarkdownParser {
  const _FencedCodeParser();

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

    return [paragraphNode(text: element.textContent.trimRight())];
  }
}

const testDocument = '''{
  "document": {
    "type": "page",
    "children": [
      {
        "type": "heading",
        "data": {"level": 1, "delta": [{"insert": "Heading 1"}]}
      },
      {
        "type": "heading",
        "data": {"level": 2, "delta": [{"insert": "Heading 2"}]}
      },
      {
        "type": "heading",
        "data": {"level": 3, "delta": [{"insert": "Heading 3"}]}
      },
      {"type": "divider"}
    ]
  }
}''';

const markdownDocument = """
# Heading 1
## Heading 2
### Heading 3
---""";

const markdownDocumentEncoded = """
# Heading 1
## Heading 2
### Heading 3
---
""";
