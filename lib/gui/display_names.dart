/// Purely cosmetic renaming of the two special terminals.
///
/// The engine keeps working with the names `EPSILON` and `SPACE`; only what is
/// painted on screen changes, so a node label never leaks back into a call to
/// [BNFInterface].
library;

/// The label to draw for a node named [nodeName].
///
/// `EPSILON` is shown as the empty-string symbol and `SPACE` as a quoted
/// space, so that both stay visible inside a node box.
String displayLabel(String nodeName) {
  switch (nodeName) {
    case 'EPSILON':
      return 'ε';
    case 'SPACE':
      return "' '";
    default:
      return nodeName;
  }
}
