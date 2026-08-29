import 'package:flutter/material.dart';

import '../../node.dart';
import 'parse_tree_view.dart';

/// Shows the parse tree of a successfully validated string in a popup, drawn
/// with the same pannable and zoomable canvas as the explorer, but read-only.
Future<void> showParseTreeDialog({
  required BuildContext context,
  required Node root,
  required String input,
}) {
  return showDialog<void>(
    context: context,
    builder: (BuildContext context) {
      final Size screen = MediaQuery.sizeOf(context);
      return AlertDialog(
        title: const Text('Parse tree'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 24),
        content: SizedBox(
          width: screen.width * 0.8,
          height: screen.height * 0.6,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Text(
                input,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: ParseTreeView(root: root),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      );
    },
  );
}
