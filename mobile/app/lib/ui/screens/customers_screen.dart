import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../data/database.dart';
import '../../l10n/strings_ar.dart';
import '../widgets/glass.dart';
import '../widgets/sheet.dart';
import 'files_screen.dart';

class CustomersScreen extends ConsumerWidget {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customers = ref.watch(customersProvider).value ?? const [];
    final files = ref.watch(filesProvider).value ?? const [];
    return AppPage(
      title: S.customers,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Text(S.customersHint, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _add(context, ref),
            icon: const Icon(LucideIcons.userPlus),
            label: const Text(S.addCustomer),
          ),
          const SizedBox(height: 16),
          if (customers.isEmpty)
            const EmptyState(icon: LucideIcons.users, title: S.noCustomers),
          for (final c in customers)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                onTap: () => _link(context, ref, c, files),
                child: Row(
                  children: [
                    const IconCircle(LucideIcons.user),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (c.phone != null)
                            Text(
                              c.phone!,
                              textDirection: TextDirection.ltr,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          Text(
                            files
                                    .where((f) => f.id == c.defaultFileId)
                                    .firstOrNull
                                    ?.title ??
                                S.noLinkedFile,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const Icon(LucideIcons.link),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController(), phone = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(S.addCustomer),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: name,
              autofocus: true,
              decoration: const InputDecoration(labelText: S.name),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: '${S.phone} (${S.optional})',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(S.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(S.save),
          ),
        ],
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      await ref
          .read(actionsProvider)
          .addCustomer(
            name.text.trim(),
            phone.text.trim().isEmpty ? null : phone.text.trim(),
          );
    }
    name.dispose();
    phone.dispose();
  }

  /// Link an existing file, pick one from the phone, or create one from the template.
  void _link(
    BuildContext context,
    WidgetRef ref,
    Customer c,
    List<LedgerFile> files,
  ) {
    final actions = ref.read(actionsProvider);
    showAppSheet<void>(
      context,
      (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${S.linkFile}: ${c.name}',
                style: Theme.of(ctx).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              for (final f in files)
                ListTile(
                  leading: const Icon(LucideIcons.fileSpreadsheet),
                  title: Text(f.title),
                  selected: f.id == c.defaultFileId,
                  onTap: () {
                    actions.linkFile(c.id, f.id);
                    Navigator.pop(ctx);
                  },
                ),
              ListTile(
                leading: const Icon(LucideIcons.folderOpen),
                title: const Text(S.addExisting),
                onTap: () async {
                  Navigator.pop(ctx);
                  final f = await actions.pickExistingFile(customerId: c.id);
                  if (f != null) await actions.linkFile(c.id, f.id);
                },
              ),
              ListTile(
                leading: const Icon(LucideIcons.filePlus),
                title: const Text(S.newFromTemplate),
                onTap: () async {
                  Navigator.pop(ctx);
                  final f = await createFileDialog(
                    context,
                    ref,
                    initial: c.name,
                    customerId: c.id,
                  );
                  if (f != null) await actions.linkFile(c.id, f.id);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
