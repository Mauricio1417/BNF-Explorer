import 'package:flutter/material.dart';

import '../bnf_interface.dart';
import '../node.dart';
import '../parse_tree.dart';
import 'widgets/expansion_picker.dart';
import 'widgets/explorer_panel.dart';
import 'widgets/grammar_editor_panel.dart';
import 'widgets/parse_tree_dialog.dart';
import 'widgets/validation_panel.dart';

/// The single page of the app: the grammar editor on the left, the explorer on
/// the right and the string validator underneath both.
///
/// This is the only place that talks to the engine, and it does so exclusively
/// through [BNFInterface]: it never inspects a grammar, derives a string or
/// decides what a node may expand to by itself.
class ExplorerPage extends StatefulWidget {
  final BNFInterface bnf;

  const ExplorerPage({super.key, required this.bnf});

  @override
  State<ExplorerPage> createState() => _ExplorerPageState();
}

class _ExplorerPageState extends State<ExplorerPage> {
  final TextEditingController _grammarController = TextEditingController();
  final TextEditingController _inputController = TextEditingController();

  /// Whether a grammar has been loaded successfully; everything but the editor
  /// stays inert until it has.
  bool _isGrammarLoaded = false;
  String? _loadError;
  String? _loadSuccess;

  /// The root of the explorer tree, re-read from the engine after every change.
  Node? _explorerRoot;
  String _currentString = '';

  String? _validationMessage;
  bool _validationFailed = false;

  @override
  void dispose() {
    _grammarController.dispose();
    _inputController.dispose();
    super.dispose();
  }

  // --------------------------------------------------------------
  // Grammar loading
  // --------------------------------------------------------------

  void _loadGrammar() {
    try {
      widget.bnf.loadGrammarFromText(_grammarController.text);
    } on FormatException catch (error) {
      // An invalid grammar is a normal outcome here, not a crash: report the
      // message and leave the previous state untouched.
      setState(() {
        _loadError = error.message;
        _loadSuccess = null;
      });
      return;
    } on ArgumentError catch (error) {
      setState(() {
        _loadError = '${error.message}';
        _loadSuccess = null;
      });
      return;
    }

    // Loading resets the explorer to the start rule inside the engine; the
    // page only mirrors what it reports back.
    setState(() {
      _isGrammarLoaded = true;
      _loadError = null;
      _loadSuccess = 'Grammar loaded. Start rule: ${widget.bnf.getStartRule()}';
      _validationMessage = null;
      _validationFailed = false;
      _refreshExplorer();
    });
  }

  /// Re-reads the explorer tree and the string it spells out.
  ///
  /// Always called from inside a [setState] so the canvas is laid out again.
  void _refreshExplorer() {
    _explorerRoot = widget.bnf.getExplorerTree().getRoot();
    _currentString = widget.bnf.getCurrentString();
  }

  // --------------------------------------------------------------
  // Explorer
  // --------------------------------------------------------------

  Future<void> _expandNode(Node node) async {
    final List<List<String>> expansions;
    try {
      expansions = widget.bnf.getExpansions(node.name);
    } on ArgumentError catch (error) {
      _showSnackBar('${error.message}');
      return;
    }

    final List<String>? production = await showExpansionPicker(
      context: context,
      ruleName: node.name,
      expansions: expansions,
      isAlreadyExpanded: node.children.isNotEmpty,
    );
    if (production == null || !mounted) {
      return;
    }

    try {
      widget.bnf.expandNode(node.id, production);
    } on ArgumentError catch (error) {
      _showSnackBar('${error.message}');
      return;
    }
    setState(_refreshExplorer);
  }

  void _restartExplorer() {
    if (!_isGrammarLoaded) {
      return;
    }
    widget.bnf.resetExplorer();
    setState(_refreshExplorer);
  }

  // --------------------------------------------------------------
  // Validation
  // --------------------------------------------------------------

  Future<void> _validate() async {
    final String input = _inputController.text;
    final ValidationResult result = widget.bnf.validateString(input);

    setState(() {
      _validationMessage = result.message;
      _validationFailed = !result.isValid;
    });

    final ParseTree? tree = result.parseTree;
    // A failed validation only updates the message: no popup appears.
    if (!result.isValid || tree == null || !mounted) {
      return;
    }
    await showParseTreeDialog(
      context: context,
      root: tree.getRoot(),
      input: input.trim(),
    );
  }

  // --------------------------------------------------------------
  // Reset
  // --------------------------------------------------------------

  void _resetAll() {
    if (_isGrammarLoaded) {
      widget.bnf.resetExplorer();
    }
    _grammarController.clear();
    _inputController.clear();
    setState(() {
      _isGrammarLoaded = false;
      _loadError = null;
      _loadSuccess = null;
      _explorerRoot = null;
      _currentString = '';
      _validationMessage = null;
      _validationFailed = false;
    });
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // --------------------------------------------------------------
  // Build
  // --------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('BNF Explorer'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: OutlinedButton.icon(
              onPressed: _resetAll,
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Reset'),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: <Widget>[
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(
                    child: GrammarEditorPanel(
                      controller: _grammarController,
                      onLoad: _loadGrammar,
                      errorMessage: _loadError,
                      successMessage: _loadSuccess,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ExplorerPanel(
                      root: _explorerRoot,
                      currentString: _currentString,
                      onNodeTap: _expandNode,
                      onRestart: _isGrammarLoaded ? _restartExplorer : null,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: _validationMessage == null ? 122 : 152,
              child: ValidationPanel(
                controller: _inputController,
                onValidate: _validate,
                isEnabled: _isGrammarLoaded,
                resultMessage: _validationMessage,
                isFailure: _validationFailed,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
