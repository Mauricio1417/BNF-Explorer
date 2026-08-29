import 'package:flutter/material.dart';

import 'bnf.dart';
import 'gui/bnf_app.dart';

void main() {
  // The one place where the implementation is named; everything above this
  // line only knows the BNFInterface contract.
  runApp(BnfApp(bnf: BNF()));
}
