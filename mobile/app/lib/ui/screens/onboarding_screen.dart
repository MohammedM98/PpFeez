import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../l10n/strings_ar.dart';
import '../widgets/glass.dart';
import 'account_screen.dart' show GmailForm;
import 'files_screen.dart' show createFileDialog;

/// First run: welcome → link Gmail (skippable) → default ledger file (skippable).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  var _step = 0;

  void _next() => setState(() => _step++);

  Future<void> _finish() async {
    await ref.read(actionsProvider).setSetting('onboarded', '1');
    if (mounted) context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final step = switch (_step) {
      0 => [
        const IconCircle(
          LucideIcons.wallet,
          size: 88,
          color: AppColors.primaryText,
        ),
        const SizedBox(height: 24),
        Text(
          S.welcomeTitle,
          style: text.headlineSmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          S.welcomeBody,
          style: text.bodyMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
        FilledButton(onPressed: _next, child: const Text(S.start)),
      ],
      1 => [
        Text(S.linkGmailTitle, style: text.headlineSmall),
        const SizedBox(height: 8),
        Text(S.linkGmailBody, style: text.bodySmall),
        const SizedBox(height: 16),
        GmailForm(onSaved: _next, saveLabel: S.next),
        TextButton(onPressed: _next, child: const Text(S.skip)),
      ],
      _ => [
        Text(S.addLedgerTitle, style: text.headlineSmall),
        const SizedBox(height: 8),
        Text(S.addLedgerBody, style: text.bodySmall),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () async {
            if (await ref.read(actionsProvider).pickExistingFile() != null) {
              await _finish();
            }
          },
          icon: const Icon(LucideIcons.folderOpen),
          label: const Text(S.addExisting),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () async {
            if (await createFileDialog(context, ref) != null) await _finish();
          },
          icon: const Icon(LucideIcons.filePlus),
          label: const Text(S.newFromTemplate),
        ),
        TextButton(onPressed: _finish, child: const Text(S.skip)),
      ],
    };
    return AppPage(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: AnimatedSwitcher(
              duration: motion(context, 250),
              child: Column(
                key: ValueKey(_step),
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: step,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
