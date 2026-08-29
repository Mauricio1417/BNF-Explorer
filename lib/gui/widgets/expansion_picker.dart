import 'package:flutter/material.dart';

/// Asks the user which production of [ruleName] should be applied.
///
/// [expansions] comes straight from `BNFInterface.getExpansions`; every entry
/// is shown as its tokens joined by spaces. Returns the chosen production, or
/// null when the dialog is dismissed.
Future<List<String>?> showExpansionPicker({
  required BuildContext context,
  required String ruleName,
  required List<List<String>> expansions,
  required bool isAlreadyExpanded,
}) {
  return showDialog<List<String>>(
    context: context,
    builder: (BuildContext context) {
      final ThemeData theme = Theme.of(context);
      return AlertDialog(
        title: Text('Expand $ruleName'),
        contentPadding: const EdgeInsets.only(top: 12, bottom: 8),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              if (isAlreadyExpanded)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                  child: Text(
                    'Choosing a production replaces what is already derived '
                    'below this node.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: Scrollbar(
                    child: ListView.builder(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: expansions.length,
                      itemBuilder: (BuildContext context, int index) {
                        final List<String> production = expansions[index];
                        return ListTile(
                          dense: true,
                          leading: Text(
                            '${index + 1}.',
                            style: theme.textTheme.bodySmall,
                          ),
                          title: Text(
                            production.join(' '),
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 14,
                            ),
                          ),
                          onTap: () => Navigator.of(context).pop(production),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      );
    },
  );
}
