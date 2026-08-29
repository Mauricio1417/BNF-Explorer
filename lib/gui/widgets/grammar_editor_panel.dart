import 'package:flutter/material.dart';

import 'panel.dart';

/// The left window: a plain text editor for the BNF grammar plus the Load
/// button underneath it.
class GrammarEditorPanel extends StatelessWidget {
  final TextEditingController controller;

  /// Called when the user presses Load; the page passes the editor's contents
  /// to the engine.
  final VoidCallback onLoad;

  /// The error reported by the last failed load, or null.
  final String? errorMessage;

  /// The confirmation of the last successful load, or null.
  final String? successMessage;

  const GrammarEditorPanel({
    super.key,
    required this.controller,
    required this.onLoad,
    this.errorMessage,
    this.successMessage,
  });

  @override
  Widget build(BuildContext context) {
    final String? status = errorMessage ?? successMessage;
    return Panel(
      title: 'Grammar',
      icon: Icons.edit_note_outlined,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: controller,
                expands: true,
                maxLines: null,
                minLines: null,
                textAlignVertical: TextAlignVertical.top,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 14,
                  height: 1.4,
                ),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                  hintText: '<expr> ::= <expr> + <term> | <term>\n'
                      '<term> ::= a | b',
                  hintMaxLines: 2,
                  contentPadding: EdgeInsets.all(12),
                ),
              ),
            ),
            if (status != null) ...<Widget>[
              const SizedBox(height: 10),
              StatusMessage(message: status, isError: errorMessage != null),
            ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: onLoad,
                icon: const Icon(Icons.play_arrow_outlined),
                label: const Text('Load'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
