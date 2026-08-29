import 'grammar.dart';
import 'parse_tree.dart';

/// The outcome of [BNFInterface.validateString].
///
/// [parseTree] is the derivation of the input and is only present when
/// [isValid] is true; a failed attempt produces no tree at all.
class ValidationResult {
  final bool isValid;
  final ParseTree? parseTree;
  final String message;

  ValidationResult(this.isValid, this.parseTree, this.message);
}

/// The contract the GUI talks to. It exposes everything a screen needs to
/// load a grammar, explore it and validate strings, so that no business logic
/// has to live in the widgets.
abstract class BNFInterface {
  /// The currently loaded grammar.
  Grammar get grammar;

  /// The tree the user is currently building in the explorer.
  ParseTree get explorerTree;

  /// Loads and validates the grammar written in the file at [filePath].
  ///
  /// Returns false when the file cannot be read; throws a [FormatException]
  /// when the file could be read but does not contain a valid grammar.
  bool loadGrammarFromFile(String filePath);

  /// Loads and validates the grammar written in [bnfText].
  ///
  /// Returns true on success and throws a [FormatException] describing the
  /// offending line when the text is not a valid grammar.
  bool loadGrammarFromText(String bnfText);

  /// The name of the rule derivations start from.
  String getStartRule();

  /// The names of every rule of the loaded grammar.
  List<String> getAllRuleNames();

  /// The productions of [ruleName]; `result[i][j]` is token `j` of
  /// production `i`.
  List<List<String>> getExpansions(String ruleName);

  /// Replaces the children of the explorer node [nodeId] with one node per
  /// token of [selectedExpansion], and returns the updated explorer tree.
  ParseTree expandNode(String nodeId, List<String> selectedExpansion);

  /// The tree the user is currently building in the explorer.
  ParseTree getExplorerTree();

  /// The sentential form currently spelled out by the explorer tree: its
  /// leaves, left to right, separated by single spaces.
  String getCurrentString();

  /// Throws the explorer tree away and starts again from the start rule.
  void resetExplorer();

  /// Checks whether [input] can be derived from the loaded grammar and, when
  /// it can, returns the parse tree that derives it.
  ValidationResult validateString(String input);
}
