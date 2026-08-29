import 'package:flutter/material.dart';

import 'panel.dart';

/// The bottom window: one text box and a Validate button, plus the outcome of
/// the last attempt. The parse tree of a successful attempt is shown by the
/// page in a popup, not here.
class ValidationPanel extends StatelessWidget {
  final TextEditingController controller;

  /// Called when the user presses Validate or submits the field.
  final VoidCallback onValidate;

  /// The message of the last attempt, or null when nothing was tried yet.
  final String? resultMessage;

  /// Whether the last attempt failed. Only meaningful with [resultMessage].
  final bool isFailure;

  /// Whether validation can be attempted at all, i.e. a grammar is loaded.
  final bool isEnabled;

  const ValidationPanel({
    super.key,
    required this.controller,
    required this.onValidate,
    required this.isEnabled,
    this.resultMessage,
    this.isFailure = false,
  });

  @override
  Widget build(BuildContext context) {
    final String? resultMessage = this.resultMessage;
    return Panel(
      title: 'Validate a string',
      icon: Icons.rule_outlined,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                Expanded(
                  child: TextField(
                    controller: controller,
                    enabled: isEnabled,
                    onSubmitted: (_) => onValidate(),
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                    ),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      isDense: true,
                      labelText: 'String to check',
                      hintText: 'tokens separated by spaces',
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.icon(
                  onPressed: isEnabled ? onValidate : null,
                  icon: const Icon(Icons.check_outlined),
                  label: const Text('Validate'),
                ),
              ],
            ),
            if (resultMessage != null) ...<Widget>[
              const SizedBox(height: 10),
              StatusMessage(message: resultMessage, isError: isFailure),
            ],
          ],
        ),
      ),
    );
  }
}
