import 'package:flutter/material.dart';

import 'tree_layout.dart';

/// The colours a [TreePainter] uses, derived from the app theme by the widget
/// that creates the painter (a painter has no [BuildContext] of its own).
class TreeColors {
  final Color edge;
  final Color nonTerminalFill;
  final Color nonTerminalBorder;
  final Color terminalFill;
  final Color terminalBorder;
  final Color expandableBadge;
  final Color expandableBadgeLabel;

  const TreeColors({
    required this.edge,
    required this.nonTerminalFill,
    required this.nonTerminalBorder,
    required this.terminalFill,
    required this.terminalBorder,
    required this.expandableBadge,
    required this.expandableBadgeLabel,
  });

  /// A palette that keeps terminals and non-terminals clearly distinct while
  /// staying inside [scheme].
  factory TreeColors.fromScheme(ColorScheme scheme) {
    return TreeColors(
      edge: scheme.outline,
      nonTerminalFill: scheme.primaryContainer,
      nonTerminalBorder: scheme.primary,
      terminalFill: scheme.tertiaryContainer,
      terminalBorder: scheme.tertiary,
      expandableBadge: scheme.primary,
      expandableBadgeLabel: scheme.onPrimary,
    );
  }
}

/// Paints a [TreeLayout]: first every edge, then every node box on top, so the
/// lines always sit behind the boxes.
class TreePainter extends CustomPainter {
  static const double _cornerRadius = 10;
  static const double _badgeRadius = 8;

  final TreeLayout layout;
  final TreeColors colors;

  /// Whether the "tap to expand" badge is drawn on unexpanded non-terminals.
  /// It is hidden for read-only trees such as the validation result.
  final bool showExpandHints;

  const TreePainter({
    required this.layout,
    required this.colors,
    this.showExpandHints = true,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _paintEdges(canvas);
    _paintNodes(canvas);
  }

  void _paintEdges(Canvas canvas) {
    final Paint stroke = Paint()
      ..color = colors.edge
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (final TreeEdge edge in layout.edges) {
      canvas.drawLine(edge.from, edge.to, stroke);
    }
  }

  void _paintNodes(Canvas canvas) {
    for (final PositionedNode positioned in layout.nodes) {
      final bool isTerminal = positioned.node.isTerminal;
      final RRect box = RRect.fromRectAndRadius(
        positioned.rect,
        const Radius.circular(_cornerRadius),
      );

      canvas.drawRRect(
        box,
        Paint()
          ..style = PaintingStyle.fill
          ..color = isTerminal ? colors.terminalFill : colors.nonTerminalFill,
      );
      canvas.drawRRect(
        box,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = isTerminal
              ? colors.terminalBorder
              : colors.nonTerminalBorder,
      );

      final TextPainter label = positioned.label;
      label.paint(
        canvas,
        Offset(
          positioned.rect.center.dx - label.width / 2,
          positioned.rect.center.dy - label.height / 2,
        ),
      );

      if (showExpandHints &&
          positioned.isExpandable &&
          !positioned.isExpanded) {
        _paintExpandBadge(canvas, positioned.rect.topRight);
      }
    }
  }

  /// A small "+" telling the user this node still has productions to pick.
  void _paintExpandBadge(Canvas canvas, Offset corner) {
    canvas.drawCircle(
      corner,
      _badgeRadius,
      Paint()..color = colors.expandableBadge,
    );
    final Paint stroke = Paint()
      ..color = colors.expandableBadgeLabel
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    const double arm = _badgeRadius / 2;
    canvas.drawLine(
      corner.translate(-arm, 0),
      corner.translate(arm, 0),
      stroke,
    );
    canvas.drawLine(
      corner.translate(0, -arm),
      corner.translate(0, arm),
      stroke,
    );
  }

  @override
  bool shouldRepaint(TreePainter oldDelegate) {
    // The layout is rebuilt from scratch whenever the tree changes, so a new
    // instance means new geometry to paint.
    return oldDelegate.layout != layout ||
        oldDelegate.colors != colors ||
        oldDelegate.showExpandHints != showExpandHints;
  }
}
