/// A single BNF rule: a name and every production it can expand to.
///
/// `expansions[i]` is production `i` of this rule and `expansions[i][j]` is
/// token `j` of that production.
class Rule {
  /// The left hand side of the `::=`, e.g. `<expr>`.
  final String name;

  /// The tokenized productions of this rule.
  final List<List<String>> expansions;

  Rule(this.name, List<List<String>> expansions)
    : expansions = List<List<String>>.unmodifiable(
        expansions.map((List<String> production) {
          if (production.isEmpty) {
            throw ArgumentError('Rule "$name" has an empty production.');
          }
          return List<String>.unmodifiable(production);
        }),
      ) {
    if (name.isEmpty) {
      throw ArgumentError('A rule must have a name.');
    }
    if (this.expansions.isEmpty) {
      throw ArgumentError('Rule "$name" must have at least one production.');
    }
  }

  @override
  String toString() =>
      '$name ::= ${expansions.map((List<String> p) => p.join(' ')).join(' | ')}';
}
