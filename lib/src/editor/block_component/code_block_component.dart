import 'package:appflowy_editor/appflowy_editor.dart';

abstract final class CodeBlockKeys {
  static const type = 'code';
  static const language = 'language';
}

Node codeBlockNode({required String text, String? language}) => Node(
      type: CodeBlockKeys.type,
      attributes: {
        blockComponentDelta: (Delta()..insert(text)).toJson(),
        if (language != null) CodeBlockKeys.language: language,
      },
    );
