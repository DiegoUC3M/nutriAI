import 'package:flutter/material.dart';

import '../data/catalog_repository.dart';
import '../l10n/app_localizations.dart';

/// No nutrition UI may read the catalog before SQLite has opened/migrated.
class CatalogGate extends StatefulWidget {
  final Widget child;
  final Future<void> Function()? initialize;
  const CatalogGate({super.key, required this.child, this.initialize});

  @override
  State<CatalogGate> createState() => _CatalogGateState();
}

class _CatalogGateState extends State<CatalogGate> {
  late Future<void> _ready;

  @override
  void initState() {
    super.initState();
    _ready = _initialize();
  }

  Future<void> _initialize() =>
      (widget.initialize ?? catalogRepository.initialize)();

  @override
  Widget build(BuildContext context) => FutureBuilder<void>(
    future: _ready,
    builder: (context, snapshot) {
      if (snapshot.connectionState == ConnectionState.done &&
          !snapshot.hasError) {
        return widget.child;
      }
      final l10n = AppLocalizations.of(context)!;
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (snapshot.hasError) ...[
                  Text(l10n.catalogLoadFailed, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  OutlinedButton(
                    onPressed: () => setState(() {
                      _ready = _initialize();
                    }),
                    child: Text(l10n.retryCatalog),
                  ),
                ] else ...[
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(l10n.loadingCatalog),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}
