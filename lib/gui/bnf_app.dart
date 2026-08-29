import 'package:flutter/material.dart';

import '../bnf_interface.dart';
import 'explorer_page.dart';

/// The root widget: theme plus the single page of the app.
///
/// The engine is injected as a [BNFInterface] so the GUI only ever sees the
/// contract, never the implementation behind it.
class BnfApp extends StatelessWidget {
  final BNFInterface bnf;

  const BnfApp({super.key, required this.bnf});

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF3F51B5),
    );
    return MaterialApp(
      title: 'BNF Explorer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        scaffoldBackgroundColor: scheme.surfaceContainerLowest,
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: scheme.outlineVariant),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: scheme.surfaceContainerLowest,
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
        ),
      ),
      home: ExplorerPage(bnf: bnf),
    );
  }
}
