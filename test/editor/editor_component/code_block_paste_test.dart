import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const codeText = '**literal**\n3. item';
  const clipboard = '<pre><code class="language-text">$codeText</code></pre>';

  for (final useHtmlHandler in [false, true]) {
    testWidgets('preserves pasted code between text ($useHtmlHandler)', (
      tester,
    ) async {
      final editor = EditorState(document: markdownToDocument('beforeafter'));
      addTearDown(editor.dispose);
      editor.selection = Selection.collapsed(Position(path: [0], offset: 6));

      if (useHtmlHandler) {
        pasteHTML(editor, clipboard);
        await tester.pump();
      } else {
        await editor.pasteSingleLineNode(
          codeBlockNode(text: codeText, language: 'text'),
        );
      }

      final saved = markdownToDocument(documentToMarkdown(editor.document));
      addTearDown(saved.dispose);
      final blocks = saved.root.children;
      expect(
        blocks.map((node) => node.type),
        ['paragraph', 'code', 'paragraph'],
      );
      expect(
        blocks.map((node) => node.delta?.toPlainText()),
        ['before', codeText, 'after'],
      );
      expect(editor.selection?.start.path, [1]);
      await tester.pump(const Duration(milliseconds: 100));
    });
  }
}
