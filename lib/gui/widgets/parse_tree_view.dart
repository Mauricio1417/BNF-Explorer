import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../node.dart';
import '../painting/tree_layout.dart';
import '../painting/tree_painter.dart';

/// A pannable and zoomable canvas that draws the tree rooted at [root].
///
/// The widget owns no grammar knowledge: it lays the nodes out, paints them
/// and reports taps on a node back through [onNodeTap].
class ParseTreeView extends StatefulWidget {
  /// The root of the tree to draw.
  final Node root;

  /// Called when the user taps a node box. When null the tree is read-only.
  final ValueChanged<Node>? onNodeTap;

  const ParseTreeView({super.key, required this.root, this.onNodeTap});

  @override
  State<ParseTreeView> createState() => _ParseTreeViewState();
}

class _ParseTreeViewState extends State<ParseTreeView> {
  final TransformationController _transformation = TransformationController();

  @override
  void dispose() {
    _transformation.dispose();
    super.dispose();
  }

  void _handleTapUp(TapUpDetails details, TreeLayout layout) {
    final ValueChanged<Node>? onNodeTap = widget.onNodeTap;
    if (onNodeTap == null) {
      return;
    }
    final PositionedNode? tapped = layout.nodeAt(details.localPosition);
    // Terminals are leaves with nothing to choose from, so they stay inert.
    if (tapped != null && tapped.isExpandable) {
      onNodeTap(tapped.node);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    // Recomputed on every build, i.e. every time the tree changed.
    final TreeLayout layout = TreeLayout.compute(
      widget.root,
      theme.textTheme.labelLarge!.copyWith(
        color: theme.colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
    );

    return ClipRect(
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                // A tree smaller than the viewport is centred in it; a bigger
                // one simply overflows and is reached by panning.
                final Size canvas = Size(
                  math.max(layout.size.width, constraints.maxWidth),
                  math.max(layout.size.height, constraints.maxHeight),
                );
                return InteractiveViewer(
                  transformationController: _transformation,
                  constrained: false,
                  minScale: 0.2,
                  maxScale: 3,
                  boundaryMargin: const EdgeInsets.all(400),
                  child: SizedBox.fromSize(
                    size: canvas,
                    child: Center(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (TapUpDetails details) =>
                            _handleTapUp(details, layout),
                        child: CustomPaint(
                          size: layout.size,
                          painter: TreePainter(
                            layout: layout,
                            colors: TreeColors.fromScheme(theme.colorScheme),
                            showExpandHints: widget.onNodeTap != null,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Positioned(
            right: 8,
            bottom: 8,
            child: Tooltip(
              message: 'Reset the view',
              child: Material(
                color: theme.colorScheme.surfaceContainerHighest,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: IconButton(
                  icon: const Icon(Icons.center_focus_strong_outlined),
                  onPressed: () => _transformation.value = Matrix4.identity(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
