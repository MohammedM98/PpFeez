// Riverpod wiring for the ledger engine; the UI reads these.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'documents.dart';
import 'ledger.dart';
import 'xlsx_ledger_writer.dart';

const ledgerTemplateAsset = 'assets/templates/ledger_template.xlsx';

/// Pick / create / read / write ledger files (SAF).
final documentStoreProvider = Provider<DocumentStore>(
  (ref) => const SafDocumentStore(),
);

final ledgerWriterProvider = Provider<LedgerWriter>(
  (ref) => XlsxLedgerWriter(
    ref.watch(documentStoreProvider),
    backupDir: () async => Directory(
      '${(await getApplicationSupportDirectory()).path}/ledger_backups',
    ),
    template: () async =>
        (await rootBundle.load(ledgerTemplateAsset)).buffer.asUint8List(),
  ),
);
