import 'dart:io';

import 'bnf_interface.dart';
import 'grammar.dart';
import 'node.dart';
import 'parse_tree.dart';
import 'rule.dart';

/// State carried through one run of the recursive descent validator.
///
/// It holds the input tokens, the current position in them, the id source for
/// the nodes built along the way, and [continuation]: the obligation "the rest
/// of the parse, everything that must still match after the token currently
/// being tried". Calling it is what lets a match at an earlier position be
/// rejected because of a failure further right, which is what full
/// backtracking requires.
class ParseContext {
  final List<String> tokens;
  int position = 0;
  int idCounter = 0;
  bool Function() continuation = () => true;

  /// The `rule@position` pairs currently being attempted, used to stop left
  /// recursion. Every production consumes at least one token, so re-entering
  /// the same rule at the same position means the grammar is left recursive
  /// and the attempt can never terminate.
  final Set<String> active = <String>{};

  ParseContext(this.tokens);
}

/// Manager class: it owns the grammar and the explorer tree, parses BNF text,
/// drives the explorer, and validates strings.
class BNF implements BNFInterface {
  /// Safety net on how deeply a derivation may nest, so that a pathological
  /// grammar fails instead of exhausting the stack. It is far above what a
  /// normal derivation needs: depth grows by roughly one level per token of
  /// the input.
  static const int _maxDepth = 2000;

  Grammar? _grammar;
  ParseTree? _explorerTree;

  @override
  Grammar get grammar {
    final Grammar? grammar = _grammar;
    if (grammar == null) {
      throw StateError('No grammar has been loaded yet.');
    }
    return grammar;
  }

  @override
  ParseTree get explorerTree {
    final ParseTree? tree = _explorerTree;
    if (tree == null) {
      throw StateError('No grammar has been loaded yet.');
    }
    return tree;
  }

  // --------------------------------------------------------------
  // Grammar loading
  // --------------------------------------------------------------

  @override
  bool loadGrammarFromFile(String filePath) {
    final String text;
    try {
      text = File(filePath).readAsStringSync();
    } on FileSystemException {
      return false;
    }
    return loadGrammarFromText(text);
  }

  @override
  bool loadGrammarFromText(String bnfText) {
    // Productions are collected per rule name so that a rule declared on
    // several lines is merged into a single rule.
    final Map<String, List<List<String>>> collected =
        <String, List<List<String>>>{};
    String? startRule;

    final List<String> lines = bnfText.split('\n');
    for (int i = 0; i < lines.length; i++) {
      final String line = lines[i].trim();
      final int lineNumber = i + 1;
      if (line.isEmpty) {
        continue;
      }

      final int separator = line.indexOf('::=');
      if (separator < 0) {
        throw FormatException('Line $lineNumber: missing "::=".', bnfText);
      }

      final String ruleName = line.substring(0, separator).trim();
      if (!_isNonTerminal(ruleName)) {
        throw FormatException(
          'Line $lineNumber: the left side of "::=" must be a non-terminal '
          'wrapped in < and >, found "$ruleName".',
          bnfText,
        );
      }

      final String body = line.substring(separator + 3).trim();
      if (body.isEmpty) {
        throw FormatException(
          'Line $lineNumber: rule $ruleName has nothing after "::=".',
          bnfText,
        );
      }

      final List<List<String>> expansions = <List<String>>[];
      for (final String alternative in body.split('|')) {
        final List<String> production = alternative
            .split(RegExp(r'\s+'))
            .where((String token) => token.isNotEmpty)
            .toList();
        if (production.isEmpty) {
          throw FormatException(
            'Line $lineNumber: rule $ruleName has an empty production.',
            bnfText,
          );
        }
        for (final String token in production) {
          if (_isMalformed(token)) {
            throw FormatException(
              'Line $lineNumber: malformed token "$token" in rule $ruleName.',
              bnfText,
            );
          }
        }
        expansions.add(production);
      }

      collected
          .putIfAbsent(ruleName, () => <List<String>>[])
          .addAll(expansions);
      startRule ??= ruleName;
    }

    if (startRule == null) {
      throw FormatException('The grammar is empty.', bnfText);
    }

    // Every non-terminal that is used must be defined (also enforced by
    // Grammar as OCL C2, repeated here to report which rule is missing).
    for (final MapEntry<String, List<List<String>>> entry
        in collected.entries) {
      for (final List<String> production in entry.value) {
        for (final String token in production) {
          if (_isNonTerminal(token) && !collected.containsKey(token)) {
            throw FormatException(
              'Non-terminal $token is used in rule ${entry.key} but never '
              'defined.',
              bnfText,
            );
          }
        }
      }
    }

    final Map<String, Rule> rules = <String, Rule>{
      for (final MapEntry<String, List<List<String>>> entry
          in collected.entries)
        entry.key: Rule(entry.key, entry.value),
    };

    _grammar = Grammar(rules, startRule);
    resetExplorer();
    return true;
  }

  // --------------------------------------------------------------
  // Grammar inspection
  // --------------------------------------------------------------

  @override
  String getStartRule() => grammar.getStartRule();

  @override
  List<String> getAllRuleNames() => grammar.getAllRuleNames();

  // --------------------------------------------------------------
  // Explorer
  // --------------------------------------------------------------

  @override
  List<List<String>> getExpansions(String ruleName) =>
      grammar.getRule(ruleName).expansions;

  @override
  ParseTree expandNode(String nodeId, List<String> selectedExpansion) {
    final ParseTree tree = explorerTree;
    final Node node = tree.getNode(nodeId);
    if (node.isTerminal) {
      throw ArgumentError(
        'Node "${node.name}" ($nodeId) is a terminal and cannot be expanded.',
      );
    }

    final List<List<String>> expansions = grammar.getRule(node.name).expansions;
    final bool isKnownExpansion = expansions.any((List<String> expansion) {
      if (expansion.length != selectedExpansion.length) {
        return false;
      }
      for (int i = 0; i < expansion.length; i++) {
        if (expansion[i] != selectedExpansion[i]) {
          return false;
        }
      }
      return true;
    });
    if (!isKnownExpansion) {
      throw ArgumentError(
        '"${selectedExpansion.join(' ')}" is not a production of '
        '${node.name}.',
      );
    }

    // Re-expanding a node replaces whatever was derived below it.
    tree.clearChildren(nodeId);
    for (final String token in selectedExpansion) {
      tree.addChild(nodeId, token, grammar.isTerminal(token));
    }
    return tree;
  }

  @override
  ParseTree getExplorerTree() => explorerTree;

  @override
  String getCurrentString() {
    final List<String> leaves = <String>[];
    final List<Node> pending = <Node>[explorerTree.getRoot()];
    while (pending.isNotEmpty) {
      final Node node = pending.removeLast();
      if (node.isLeaf()) {
        leaves.add(node.name);
      } else {
        pending.addAll(node.children.reversed);
      }
    }
    return leaves.join(' ');
  }

  @override
  void resetExplorer() {
    _explorerTree = ParseTree(grammar.getStartRule(), false);
  }

  // --------------------------------------------------------------
  // Validator
  // --------------------------------------------------------------

  @override
  ValidationResult validateString(String input) {
    final Grammar grammar = this.grammar;
    final String trimmed = input.trim();
    final List<String> tokens = trimmed.isEmpty
        ? <String>[]
        : trimmed.split(RegExp(r'\s+'));

    if (tokens.isEmpty) {
      return ValidationResult(false, null, 'The input is empty.');
    }

    final ParseContext ctx = ParseContext(tokens);
    // The parse is only accepted when the start rule matches *and* every
    // input token has been consumed, so a derivation that stops short is
    // rejected and the parser keeps backtracking.
    ctx.continuation = () => ctx.position == ctx.tokens.length;

    final Node? root = _matchNonTerminal(
      grammar,
      grammar.getStartRule(),
      ctx,
      0,
    );
    if (root == null || ctx.position != tokens.length) {
      return ValidationResult(
        false,
        null,
        '"$trimmed" cannot be derived from ${grammar.getStartRule()}.',
      );
    }
    return ValidationResult(
      true,
      ParseTree.fromRoot(root),
      '"$trimmed" is valid.',
    );
  }

  // --------------------------------------------------------------
  // Private parsing helpers
  // --------------------------------------------------------------

  /// Whether [token] is a well formed non-terminal, i.e. wrapped in `<` and
  /// `>` with a non-empty name and no nested bracket.
  bool _isNonTerminal(String token) {
    if (token.length <= 2 || !token.startsWith('<') || !token.endsWith('>')) {
      return false;
    }
    final String name = token.substring(1, token.length - 1);
    return !name.contains('<') && !name.contains('>');
  }

  /// Whether [token] uses a bracket without being a well formed non-terminal,
  /// e.g. `<foo` or `foo>`.
  bool _isMalformed(String token) {
    if (!token.contains('<') && !token.contains('>')) {
      return false;
    }
    return !_isNonTerminal(token);
  }

  // --------------------------------------------------------------
  // Private recursive-descent validator internals
  //
  // Each helper returns the node it matched, or null when it failed, and
  // leaves ctx.position exactly as it found it on failure. A helper only
  // reports success once ctx.continuation() has confirmed that the rest of
  // the parse succeeds too, so a choice made here can still be undone by a
  // failure further right.
  // --------------------------------------------------------------

  Node? _matchNonTerminal(
    Grammar grammar,
    String ruleName,
    ParseContext ctx,
    int depth,
  ) {
    if (depth > _maxDepth || !grammar.hasRule(ruleName)) {
      return null;
    }
    final int savedPosition = ctx.position;
    // A rule that is already being attempted at this very position is left
    // recursion; recursive descent cannot derive anything new from it, so the
    // attempt fails here instead of looping forever.
    final String frame = '$ruleName@$savedPosition';
    if (!ctx.active.add(frame)) {
      return null;
    }
    try {
      final Rule rule = grammar.getRule(ruleName);
      for (final List<String> production in rule.expansions) {
        final Node? node = _matchProduction(
          grammar,
          ruleName,
          production,
          ctx,
          depth,
        );
        if (node != null) {
          return node;
        }
        ctx.position = savedPosition;
      }
      ctx.position = savedPosition;
      return null;
    } finally {
      ctx.active.remove(frame);
    }
  }

  Node? _matchProduction(
    Grammar grammar,
    String ruleName,
    List<String> production,
    ParseContext ctx,
    int depth,
  ) {
    final List<Node?> children = List<Node?>.filled(production.length, null);
    final bool Function() outerContinuation = ctx.continuation;

    // Matches production[index..] and then whatever had to follow the whole
    // production. Token `index` is only kept if this returns true, so an
    // earlier token is free to be matched a different way when a later one
    // fails.
    bool matchFrom(int index) {
      if (index == production.length) {
        return outerContinuation();
      }
      final int savedPosition = ctx.position;
      final bool Function() savedContinuation = ctx.continuation;
      ctx.continuation = () => matchFrom(index + 1);
      final Node? child = _matchToken(
        grammar,
        production[index],
        ctx,
        depth + 1,
      );
      ctx.continuation = savedContinuation;
      if (child != null) {
        children[index] = child;
        return true;
      }
      ctx.position = savedPosition;
      return false;
    }

    final int savedPosition = ctx.position;
    final bool Function() savedContinuation = ctx.continuation;
    final bool matched = matchFrom(0);
    ctx.continuation = savedContinuation;
    if (!matched) {
      ctx.position = savedPosition;
      return null;
    }

    final Node node = Node('n${ctx.idCounter++}', ruleName, false);
    for (final Node? child in children) {
      node.addChild(child!);
    }
    return node;
  }

  Node? _matchToken(
    Grammar grammar,
    String token,
    ParseContext ctx,
    int depth,
  ) {
    if (depth > _maxDepth) {
      return null;
    }
    if (!grammar.isTerminal(token)) {
      return _matchNonTerminal(grammar, token, ctx, depth);
    }
    // A terminal, including EPSILON and SPACE, matches by exact equality.
    if (ctx.position >= ctx.tokens.length || ctx.tokens[ctx.position] != token) {
      return null;
    }
    final int savedPosition = ctx.position;
    ctx.position++;
    if (ctx.continuation()) {
      return Node('n${ctx.idCounter++}', token, true);
    }
    ctx.position = savedPosition;
    return null;
  }
}
