import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/input.dart';
import '../../app/providers.dart';
import '../../app/rows.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../l10n/strings_ar.dart';
import '../../ledger/ledger.dart';
import '../widgets/controls.dart';
import '../widgets/glass.dart';
import '../widgets/money.dart';

/// Record a payment: a "دفعة" row in the chosen sheet (SPEC §8.6).
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, this.fileId});
  final int? fileId;
  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  int? _fileId;
  var _currency = 'USD';
  var _date = clock.now();
  String? _method, _network;
  final _amount = TextEditingController();
  final _txId = TextEditingController();
  final _wallet = TextEditingController();
  final _note = TextEditingController();
  var _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fileId = widget.fileId;
    _amount.addListener(() => setState(() {}));
    if (_fileId != null) _fill(_fileId!);
  }

  @override
  void dispose() {
    for (final c in [_amount, _txId, _wallet, _note]) {
      c.dispose();
    }
    super.dispose();
  }

  /// The last values used for this file come back pre-filled.
  Future<void> _fill(int fileId) async {
    final last = await ref.read(actionsProvider).lastPayment(fileId);
    if (last == null || !mounted) return;
    setState(() {
      _currency = last.currency;
      _method = last.method;
      _network = last.network;
      _wallet.text = last.wallet ?? '';
    });
  }

  Future<void> _save(LedgerFile file, SheetInfo sheet) async {
    final amount = parseMinor(_amount.text, 'USD');
    if (amount == null || amount <= 0) {
      setState(() => _error = S.invalidAmount);
      return;
    }
    String? opt(TextEditingController c) =>
        c.text.trim().isEmpty ? null : c.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(actionsProvider)
          .recordPayment(
            file: file,
            sheet: sheet.name,
            currency: _currency,
            amountMinor: amount,
            paidAt: _date,
            method: _method,
            network: _network,
            txId: opt(_txId),
            wallet: opt(_wallet),
            note: opt(_note),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(S.paymentSaved)));
      Navigator.pop(context);
    } on LedgerException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final files = ref.watch(filesProvider).value ?? const [];
    final file =
        files.where((f) => f.id == _fileId).firstOrNull ??
        files.where((f) => f.isDefault).firstOrNull ??
        files.firstOrNull;
    if (file == null) {
      return const AppPage(
        title: S.recordPayment,
        body: EmptyState(icon: LucideIcons.fileX, title: S.chooseFileFirst),
      );
    }
    final info = ref.watch(fileInfoProvider(file.uri)).value;
    final sheet = info?.sheets
        .where((s) => s.currency == _currency)
        .firstOrNull;
    final before = sheet?.summary.remaining ?? 0;
    final amount = parseMinor(_amount.text, 'USD') ?? 0;
    return AppPage(
      title: S.recordPayment,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          DropdownButtonFormField<int>(
            initialValue: file.id,
            decoration: const InputDecoration(labelText: S.file),
            items: [
              for (final f in files)
                DropdownMenuItem(value: f.id, child: Text(f.title)),
            ],
            onChanged: (id) {
              setState(() => _fileId = id);
              if (id != null) _fill(id);
            },
          ),
          const SizedBox(height: 12),
          Text(S.sheet, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 6),
          SegmentedPills(
            values: sheetCurrencies,
            labels: [for (final c in sheetCurrencies) S.sheetName(c)],
            selected: _currency,
            onChanged: (c) => setState(() => _currency = c),
          ),
          const SizedBox(height: 12),
          GlassCard(
            radius: AppRadius.tile,
            child: Row(
              children: [
                Expanded(
                  child: _remaining(context, S.remainingBefore, before, null),
                ),
                const Icon(
                  LucideIcons.arrowLeft,
                  color: AppColors.textSecondary,
                ),
                Expanded(
                  child: _remaining(
                    context,
                    S.remainingAfter,
                    before - amount,
                    AppColors.primaryText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              labelText: '${S.amount} (USD)',
              suffixIcon: TextButton(
                onPressed: before > 0
                    ? () => _amount.text = formatPlain(before, 'USD')
                    : null,
                child: const Text(S.fullRemaining),
              ),
            ),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(LucideIcons.calendar),
            title: const Text(S.date),
            trailing: Text(formatDate(_date), textDirection: TextDirection.ltr),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: DateTime(2020),
                lastDate: clock.now().add(const Duration(days: 1)),
              );
              if (d != null) setState(() => _date = d);
            },
          ),
          const SizedBox(height: 4),
          _dropdown(
            S.method,
            paymentMethods,
            _method,
            (v) => setState(() => _method = v),
          ),
          const SizedBox(height: 12),
          _dropdown(
            S.network,
            paymentNetworks,
            _network,
            (v) => setState(() => _network = v),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _txId,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: S.payTxId),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _wallet,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: S.wallet),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: const InputDecoration(labelText: S.note),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.negative)),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy || sheet == null ? null : () => _save(file, sheet),
            child: const Text(S.save),
          ),
        ],
      ),
    );
  }

  Widget _remaining(BuildContext context, String label, int v, Color? color) =>
      Column(
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          AmountText(
            v,
            'USD',
            color: color,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ],
      );

  Widget _dropdown(
    String label,
    List<String> values,
    String? value,
    ValueChanged<String?> onChanged,
  ) => DropdownButtonFormField<String>(
    initialValue: value,
    key: ValueKey('$label$value'),
    decoration: InputDecoration(labelText: label),
    items: [for (final v in values) DropdownMenuItem(value: v, child: Text(v))],
    onChanged: onChanged,
  );
}
