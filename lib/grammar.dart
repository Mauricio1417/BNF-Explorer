import 'rule.dart';

/// A loaded BNF grammar: every [Rule] keyed by its own name, plus the name of
/// the rule a derivation starts from.
///
/// The constructor enforces the OCL invariants of this class:
///  * C1 `StartRuleIsDefined`
///  * C2 `NoUndefinedNonTerminals`
///  * C3 `RuleKeyMatchesName`
///
/// The rule map is stored unmodifiable, so an instance that was built cannot
/// later drift out of those invariants.
class Grammar {
  final Map<String, Rule> _rules;
  final String _startRule;

  Grammar(Map<String, Rule> rules, String startRule)
    : _rules = Map<String, Rule>.unmodifiable(rules),
      _startRule = startRule {
    // Multiplicity: a grammar owns at least one rule.
    if (_rules.isEmpty) {
      throw ArgumentError('A grammar must contain at least one rule.');
    }
    // C3: each rule is stored under a key equal to its own name.
    for (final MapEntry<String, Rule> entry in _rules.entries) {
      if (entry.value.name != entry.key) {
        throw ArgumentError(
          'OCL C3 violated: rule "${entry.value.name}" is stored under key '
          '"${entry.key}".',
        );
      }
    }
    // C1: the start rule must be a defined rule.
    if (!_rules.containsKey(_startRule)) {
      throw ArgumentError(
        'OCL C1 violated: start rule "$_startRule" is not defined.',
      );
    }
    // C2: every non-terminal referenced in a production must be defined.
    for (final Rule rule in _rules.values) {
      for (final List<String> production in rule.expansions) {
        for (final String token in production) {
          if (!isTerminal(token) && !_rules.containsKey(token)) {
            throw ArgumentError(
              'OCL C2 violated: non-terminal "$token" used in rule '
              '"${rule.name}" is never defined.',
            );
          }
        }
      }
    }
  }

  /// Every rule of this grammar, keyed by rule name.
  Map<String, Rule> get rules => _rules;

  /// The name of the rule a derivation starts from.
  String get startRule => _startRule;

  /// Returns the rule named [ruleName].
  ///
  /// Throws an [ArgumentError] if the rule is not defined.
  Rule getRule(String ruleName) {
    final Rule? rule = _rules[ruleName];
    if (rule == null) {
      throw ArgumentError('Rule "$ruleName" is not defined in this grammar.');
    }
    return rule;
  }

  String getStartRule() => _startRule;

  bool hasRule(String ruleName) => _rules.containsKey(ruleName);

  /// The names of every rule, in the order they were declared.
  List<String> getAllRuleNames() => List<String>.unmodifiable(_rules.keys);

  /// A token is a non-terminal when it is wrapped in `<` and `>`; everything
  /// else, including the special tokens `EPSILON` and `SPACE`, is a terminal.
  bool isTerminal(String token) {
    return !(token.length > 2 &&
        token.startsWith('<') &&
        token.endsWith('>'));
  }

  @override
  String toString() => _rules.values.join('\n');
}
