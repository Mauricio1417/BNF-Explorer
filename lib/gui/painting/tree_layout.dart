import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../../node.dart';
import '../display_names.dart';

/// One node of a tree, measured and placed on the canvas.
class PositionedNode {
  /// The engine node this box stands for.
  final Node node;

  /// Where the box is drawn.
  final Rect rect;

  /// The label of the node, already laid out so the painter only has to paint
  /// it.
  final TextPainter label;

  const PositionedNode(this.node, this.rect, this.label);

  /// Whether tapping this node can expand it: only non-terminals have
  /// productions to choose from.
  bool get isExpandable => !node.isTerminal;

  /// Whether a production has already been chosen for this node.
  bool get isExpanded => node.children.isNotEmpty;
}

/// A parent-to-child line of the tree.
class TreeEdge {
  final Offset from;
  final Offset to;

  const TreeEdge(this.from, this.to);
}

/// The geometry of a parse tree: every node box, every edge and the size of
/// the canvas they need.
///
/// Widths are computed bottom up: a leaf reserves exactly one slot and an
/// internal node reserves the sum of its children's widths, so a node's
/// horizontal footprint is as wide as its whole subtree. Children are then
/// laid out left to right inside that footprint and the parent is centred over
/// the span they cover. The vertical position is simply `depth * levelHeight`.
class TreeLayout {
  /// Height of a node box.
  static const double nodeHeight = 40;

  /// Vertical distance between two consecutive depths.
  static const double levelHeight = 96;

  /// Free space kept between two neighbouring slots.
  static const double slotGap = 24;

  /// Horizontal padding inside a node box.
  static const double labelPadding = 14;

  /// Smallest slot a node may reserve, so that tiny labels still look even.
  static const double minSlotWidth = 84;

  /// Empty space kept around the whole drawing.
  static const double canvasMargin = 40;

  /// Every node of the tree, in no particular order.
  final List<PositionedNode> nodes;

  /// Every parent-to-child line of the tree.
  final List<TreeEdge> edges;

  /// The area the drawing occupies, margins included.
  final Size size;

  const TreeLayout._(this.nodes, this.edges, this.size);

  /// Measures and places every node of the tree rooted at [root].
  ///
  /// All labels are measured with [labelStyle] first and one common slot width
  /// is derived from the widest of them, so no label is ever clipped and every
  /// leaf still reserves the same fixed slot.
  factory TreeLayout.compute(Node root, TextStyle labelStyle) {
    final Map<String, TextPainter> labels = <String, TextPainter>{};
    double widestLabel = 0;

    void measureLabels(Node node) {
      final TextPainter painter = TextPainter(
        text: TextSpan(text: displayLabel(node.name), style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout();
      labels[node.id] = painter;
      widestLabel = math.max(widestLabel, painter.width);
      for (final Node child in node.children) {
        measureLabels(child);
      }
    }

    measureLabels(root);

    final double boxWidth = math.max(
      minSlotWidth - slotGap,
      widestLabel + 2 * labelPadding,
    );
    final double slotWidth = boxWidth + slotGap;

    // Bottom-up width: one slot for a leaf, the sum of the children for an
    // internal node.
    final Map<String, double> widths = <String, double>{};
    double measure(Node node) {
      double width = 0;
      if (node.isLeaf()) {
        width = slotWidth;
      } else {
        for (final Node child in node.children) {
          width += measure(child);
        }
      }
      widths[node.id] = width;
      return width;
    }

    final double totalWidth = measure(root);

    final List<PositionedNode> nodes = <PositionedNode>[];
    final List<TreeEdge> edges = <TreeEdge>[];
    int deepestLevel = 0;

    // Top-down placement: [left] is where this node's footprint starts.
    void place(Node node, double left, int depth) {
      deepestLevel = math.max(deepestLevel, depth);

      final double centerX = left + widths[node.id]! / 2;
      final double top = canvasMargin + depth * levelHeight;
      final Rect rect = Rect.fromLTWH(
        canvasMargin + centerX - boxWidth / 2,
        top,
        boxWidth,
        nodeHeight,
      );
      nodes.add(PositionedNode(node, rect, labels[node.id]!));

      double childLeft = left;
      for (final Node child in node.children) {
        place(child, childLeft, depth + 1);
        final double childCenterX = childLeft + widths[child.id]! / 2;
        edges.add(
          TreeEdge(
            rect.bottomCenter,
            Offset(
              canvasMargin + childCenterX,
              canvasMargin + (depth + 1) * levelHeight,
            ),
          ),
        );
        childLeft += widths[child.id]!;
      }
    }

    place(root, 0, 0);

    final Size size = Size(
      totalWidth + 2 * canvasMargin,
      deepestLevel * levelHeight + nodeHeight + 2 * canvasMargin,
    );
    return TreeLayout._(nodes, edges, size);
  }

  /// The node drawn at [point], or null when the point is on empty canvas.
  PositionedNode? nodeAt(Offset point) {
    for (final PositionedNode node in nodes) {
      if (node.rect.contains(point)) {
        return node;
      }
    }
    return null;
  }
}
