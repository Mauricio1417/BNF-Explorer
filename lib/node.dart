import 'dart:collection';

/// A single node of a [ParseTree].
///
/// A node knows nothing about grammars: it only stores a display [name], a
/// flag telling whether it is a terminal, and its children.
class Node {
  /// Unique identifier of this node inside its tree.
  final String id;

  /// The token this node stands for (a rule name such as `<expr>` for a
  /// non-terminal, or the literal token such as `SPACE` for a terminal).
  final String name;

  /// Whether this node is a terminal. Terminals are always leaves (OCL C6).
  final bool isTerminal;

  final List<Node> _children = <Node>[];

  Node(this.id, this.name, this.isTerminal);

  /// The children of this node, in derivation order.
  ///
  /// The returned view is unmodifiable so the tree invariants can only be
  /// changed through [addChild] / [clearChildren].
  List<Node> get children => UnmodifiableListView<Node>(_children);

  /// Appends [node] as the last child of this node.
  ///
  /// Throws a [StateError] if this node is a terminal, which would break OCL
  /// C6 (`TerminalNodesAreLeaves`).
  void addChild(Node node) {
    if (isTerminal) {
      throw StateError(
        'OCL C6 violated: terminal node "$name" ($id) cannot have children.',
      );
    }
    if (identical(node, this)) {
      throw ArgumentError('A node cannot be its own child ($id).');
    }
    _children.add(node);
  }

  /// Removes every child of this node.
  void clearChildren() {
    _children.clear();
  }

  /// Whether this node has no children.
  bool isLeaf() => _children.isEmpty;

  @override
  String toString() => 'Node($id, $name, terminal: $isTerminal)';
}
