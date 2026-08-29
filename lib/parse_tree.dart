import 'dart:collection';

import 'node.dart';

/// A tree of [Node]s.
///
/// The tree is completely decoupled from the grammar: it only offers generic
/// operations to create, attach and drop nodes. Deciding *which* names to
/// store is the job of the BNF manager class.
///
/// The following OCL invariants are enforced by construction:
///  * C4 `ChildrenRegisteredInMap` – a node is put in [nodeMap] exactly when
///    it is attached to a parent, so every child of every node in the map is
///    itself in the map under its own id.
///  * C5 `ProperTreeStructure` – nodes are created fresh by [addChild] (so a
///    node can never gain a second parent) and [ParseTree.fromRoot] rejects
///    any structure that is not a proper tree.
///  * C6 `TerminalNodesAreLeaves` – [Node.addChild] refuses terminal parents.
class ParseTree {
  late final Node _root;
  final Map<String, Node> _nodeMap = <String, Node>{};
  int _idCounter = 0;

  /// Creates a tree made of a single root node named [rootName].
  ParseTree(String rootName, bool isTerminal) {
    _root = createNode(rootName, isTerminal);
    _nodeMap[_root.id] = _root;
  }

  /// Adopts an already built structure of nodes, e.g. the derivation produced
  /// by the validator, and registers every node of it.
  ///
  /// Throws a [StateError] if [rootNode] is not a proper tree (a repeated node
  /// id, a shared node, a cycle) or if a terminal node has children.
  ParseTree.fromRoot(Node rootNode) {
    _root = rootNode;
    final List<Node> pending = <Node>[rootNode];
    while (pending.isNotEmpty) {
      final Node node = pending.removeLast();
      if (_nodeMap.containsKey(node.id)) {
        throw StateError(
          'OCL C5 violated: node id "${node.id}" appears more than once, '
          'the given structure is not a proper tree.',
        );
      }
      if (node.isTerminal && !node.isLeaf()) {
        throw StateError(
          'OCL C6 violated: terminal node "${node.name}" (${node.id}) has '
          'children.',
        );
      }
      _nodeMap[node.id] = node;
      // Keep handing out ids that cannot collide with the adopted ones.
      final int suffix = node.id.startsWith('n')
          ? (int.tryParse(node.id.substring(1)) ?? -1)
          : -1;
      if (suffix >= _idCounter) {
        _idCounter = suffix + 1;
      }
      pending.addAll(node.children);
    }
  }

  /// The root of this tree. The root never has a parent (OCL C5).
  Node get root => _root;

  /// Every node of this tree, keyed by [Node.id].
  Map<String, Node> get nodeMap => UnmodifiableMapView<String, Node>(_nodeMap);

  /// The next id that will be handed out by [createNode].
  int get idCounter => _idCounter;

  Node getRoot() => _root;

  /// Returns the node registered under [nodeId].
  ///
  /// Throws an [ArgumentError] if no such node belongs to this tree.
  Node getNode(String nodeId) {
    final Node? node = _nodeMap[nodeId];
    if (node == null) {
      throw ArgumentError('No node with id "$nodeId" in this tree.');
    }
    return node;
  }

  /// Mints a fresh, still unattached node with a unique id.
  ///
  /// The node is only registered in [nodeMap] once it becomes the root or is
  /// attached through [addChild]; a dangling node is not part of the tree and
  /// would break OCL C5.
  Node createNode(String name, bool isTerminal) {
    return Node('n${_idCounter++}', name, isTerminal);
  }

  /// Creates a node named [childName] and appends it to the node [parentId].
  ///
  /// Throws an [ArgumentError] if the parent does not belong to this tree and
  /// a [StateError] if the parent is a terminal (OCL C6).
  Node addChild(String parentId, String childName, bool isTerminal) {
    final Node parent = getNode(parentId);
    final Node child = createNode(childName, isTerminal);
    parent.addChild(child);
    _nodeMap[child.id] = child;
    return child;
  }

  /// Detaches and unregisters the whole subtree below [nodeId].
  void clearChildren(String nodeId) {
    final Node node = getNode(nodeId);
    for (final Node child in node.children) {
      _removeSubtree(child);
    }
    node.clearChildren();
  }

  void _removeSubtree(Node node) {
    for (final Node child in node.children) {
      _removeSubtree(child);
    }
    node.clearChildren();
    _nodeMap.remove(node.id);
  }
}
