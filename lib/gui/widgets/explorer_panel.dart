import 'package:flutter/material.dart';

import '../../node.dart';
import 'panel.dart';
import 'parse_tree_view.dart';

/// The right window: the tree the user expands, with the readout of the string
/// it currently spells out underneath.
class ExplorerPanel extends StatelessWidget {
  /// The root of the explorer tree, or null while no grammar is loaded.
  final Node? root;

  /// The sentential form of the tree, as reported by the engine.
  final String currentString;

  /// Called when the user taps an expandable node.
  final ValueChanged<Node> onNodeTap;

  /// Called by the "start over" action; null while no grammar is loaded.
  final VoidCallback? onRestart;

  const ExplorerPanel({
    super.key,
    required this.root,
    required this.currentString,
    required this.onNodeTap,
    this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Node? root = this.root;

    return Panel(
      title: 'Explorer',
      icon: Icons.account_tree_outlined,
      actions: <Widget>[
        IconButton(
          tooltip: 'Start the derivation over',
          visualDensity: VisualDensity.compact,
          onPressed: onRestart,
          icon: const Icon(Icons.restart_alt, size: 20),
        ),
      ],
      child: root == null
          ? const EmptyHint(
              icon: Icons.account_tree_outlined,
              message: 'Load a grammar to start building a derivation.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: ParseTreeView(root: root, onNodeTap: onNodeTap),
                ),
                const Divider(height: 1),
                Container(
                  color: theme.colorScheme.surfaceContainerLow,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Current string',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SelectableText(
                            currentString.isEmpty ? '—' : currentString,
                            maxLines: 1,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
