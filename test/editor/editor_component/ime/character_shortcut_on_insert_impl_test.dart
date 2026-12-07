import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:appflowy_editor/src/editor/editor_component/service/ime/delta_input_impl.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('character shortcut on insert', () {
    WidgetsFlutterBinding.ensureInitialized();

    test('call', () async {
      final editorState = EditorState.blank();
      editorState.selection = Selection.collapsed(
        Position(path: [0]),
      );
      await onInsert(
        const TextEditingDeltaInsertion(
          textInserted: ' \n',
          composing: TextRange.empty,
          oldText: '',
          selection: TextSelection.collapsed(offset: 0),
          insertionOffset: 0,
        ),
        editorState,
        [insertNewLine],
      );
      final nodes = editorState.document.root.children;
      expect(nodes.length, 2);
    });

    test('keeps a newline inside a code block', () async {
      final editorState = EditorState(
        document: markdownToDocument('```dart\nfirst second\n```'),
      );
      addTearDown(editorState.dispose);
      editorState.selection =
          Selection.collapsed(Position(path: [0], offset: 6));
      await onInsert(
        const TextEditingDeltaInsertion(
          textInserted: '\n',
          composing: TextRange.empty,
          oldText: 'first second',
          selection: TextSelection.collapsed(offset: 7),
          insertionOffset: 6,
        ),
        editorState,
        standardCharacterShortcutEvents,
      );

      expect(
        editorState.document.root.children.single.type,
        CodeBlockKeys.type,
      );
      expect(
        documentToMarkdown(editorState.document),
        '```dart\nfirst \nsecond\n```',
      );
    });

    test('enter on the final empty line exits a code block', () async {
      final editorState = EditorState(
        document: markdownToDocument('```dart\nfirst\n\n```'),
      );
      addTearDown(editorState.dispose);
      editorState.selection =
          Selection.collapsed(Position(path: [0], offset: 6));
      await onInsert(
        const TextEditingDeltaInsertion(
          textInserted: '\n',
          composing: TextRange.empty,
          oldText: 'first\n',
          selection: TextSelection.collapsed(offset: 7),
          insertionOffset: 6,
        ),
        editorState,
        standardCharacterShortcutEvents,
      );
      expect(
        editorState.document.root.children.last.type,
        ParagraphBlockKeys.type,
      );
      expect(editorState.selection?.start.path, [1]);
    });
  });
}
