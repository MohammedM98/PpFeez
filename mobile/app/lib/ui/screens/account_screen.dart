import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/input.dart';
import '../../app/lock.dart';
import '../../data/backup.dart';
import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../core/dates.dart';
import '../../core/money.dart';
import '../../l10n/strings_ar.dart';
import '../../mail/mail.dart';
import '../../update/update.dart';
import '../widgets/glass.dart';
import '../widgets/sheet.dart';
import 'shell.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boxes = ref.watch(mailboxesProvider).value ?? const [];
    final small = Theme.of(context).textTheme.bodySmall;
    void say(String m) =>
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
    // A backup step: success message, nothing if cancelled, a reason if it failed.
    Future<void> run(Future<bool> Function() step, String done) async {
      try {
        if (await step()) say(done);
      } on BackupException {
        say(S.backupInvalid);
      } on Exception catch (e) {
        say('${S.backupFailed} ($e)');
      }
    }

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, navBarSpace),
        children: [
          SizedBox(
            height: 56,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                S.account,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          _Group(S.general, [
            const _SettingField('owner_name', S.name),
            ListTile(
              leading: const Icon(LucideIcons.users),
              title: const Text(S.customers),
              trailing: const Icon(LucideIcons.chevronLeft),
              onTap: () => context.push('/customers'),
            ),
          ]),
          _Group(S.gmailAccounts, [
            for (final b in boxes)
              ListTile(
                leading: const Icon(LucideIcons.mail),
                title: Text(
                  b.email,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.start,
                ),
                subtitle: Text(
                  '${S.lastPull}: ${b.lastPullAt == null ? S.never : formatDateTime(b.lastPullAt!)}',
                ),
              ),
            ListTile(
              leading: const Icon(
                LucideIcons.plus,
                color: AppColors.primaryText,
              ),
              title: const Text(
                S.addGmail,
                style: TextStyle(color: AppColors.primaryText),
              ),
              onTap: () => showAppSheet<void>(
                context,
                (ctx) => SafeArea(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      0,
                      20,
                      20 + MediaQuery.viewInsetsOf(ctx).bottom,
                    ),
                    child: GmailForm(onSaved: () => Navigator.pop(ctx)),
                  ),
                ),
              ),
            ),
            const _SettingField(
              'paypal_domains',
              S.paypalDomains,
              hint: S.domainsHint,
              ltr: true,
            ),
          ]),
          _Group(S.feeEstimate, [
            Text(S.feeEstimateHint, style: small),
            const SizedBox(height: 8),
            const Row(
              children: [
                Expanded(
                  child: _SettingField(
                    'fee_est_bps',
                    S.feePercent,
                    amount: true,
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: _SettingField(
                    'fee_est_fixed',
                    '${S.feeFixed} (USD)',
                    amount: true,
                  ),
                ),
              ],
            ),
          ]),
          _Group(S.security, [
            _SettingSwitch(
              appLockKey,
              S.appLock,
              LucideIcons.fingerprint,
              // Asks once before turning on, so the owner cannot lock themselves out.
              confirmOn: (ref) async {
                final auth = ref.read(authenticatorProvider);
                if (await auth.supported()) return auth.authenticate();
                return S.lockUnavailable;
              },
            ),
            const _SettingSwitch(
              flagSecureKey,
              S.hideRecents,
              LucideIcons.eyeOff,
            ),
          ]),
          _Group(S.backup, [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => run(
                    () => ref.read(actionsProvider).exportBackup(),
                    S.backupSaved,
                  ),
                  icon: const Icon(LucideIcons.upload),
                  label: const Text(S.exportBackup),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final sure = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        content: const Text(S.importWarning),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text(S.cancel),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text(S.importBackup),
                          ),
                        ],
                      ),
                    );
                    if (sure != true) return;
                    await run(
                      () => ref.read(actionsProvider).importBackup(),
                      S.backupRestored,
                    );
                  },
                  icon: const Icon(LucideIcons.download),
                  label: const Text(S.importBackup),
                ),
              ],
            ),
          ]),
          _Group(S.updates, [
            const _SettingSwitch(
              autoCheckKey,
              S.autoCheck,
              LucideIcons.refreshCw,
              defaultOn: true,
            ),
            ListTile(
              leading: const Icon(LucideIcons.circleArrowDown),
              title: const Text(S.checkNow),
              onTap: () async {
                final r = await ref
                    .read(updateServiceProvider)
                    .checkForUpdate();
                if (!context.mounted) return;
                if (r == null) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(const SnackBar(content: Text(S.upToDate)));
                } else {
                  showUpdateDialog(context, ref, r);
                }
              },
            ),
          ]),
          _Group(S.about, [
            ListTile(
              leading: const Icon(LucideIcons.info),
              title: const Text(S.appTitle),
              subtitle: Text(
                S.version(ref.watch(appVersionProvider).value ?? ''),
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.children);
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SectionHeader(title),
      GlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ],
  );
}

/// A text setting saved as it is typed. [amount] fields store integer minor units
/// (a percent like `4.4` becomes 440 basis points).
class _SettingField extends ConsumerWidget {
  const _SettingField(
    this.keyName,
    this.label, {
    this.hint,
    this.ltr = false,
    this.amount = false,
  });
  final String keyName, label;
  final String? hint;
  final bool ltr, amount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(settingProvider(keyName));
    if (value.isLoading) return const SizedBox(height: 64);
    final stored = value.value;
    final minor = int.tryParse(stored ?? '');
    final shown = amount
        ? (minor == null ? '' : formatPlain(minor, 'USD'))
        : stored;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextFormField(
        initialValue: shown,
        textDirection: ltr || amount ? TextDirection.ltr : null,
        keyboardType: amount
            ? const TextInputType.numberWithOptions(decimal: true)
            : null,
        decoration: InputDecoration(labelText: label, hintText: hint),
        onChanged: (v) {
          // Empty clears the setting (e.g. no fee estimate).
          final save = amount && v.trim().isNotEmpty
              ? parseMinor(v, 'USD')?.toString()
              : v.trim();
          if (save != null) ref.read(actionsProvider).setSetting(keyName, save);
        },
      ),
    );
  }
}

class _SettingSwitch extends ConsumerWidget {
  const _SettingSwitch(
    this.keyName,
    this.label,
    this.icon, {
    this.defaultOn = false,
    this.confirmOn,
  });
  final String keyName, label;
  final IconData icon;
  final bool defaultOn;

  /// Before turning on: true to go ahead, false to stay off, or a message to show.
  final Future<Object> Function(WidgetRef ref)? confirmOn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(settingProvider(keyName)).value;
    final on = v == null ? defaultOn : v == '1';
    return SwitchListTile(
      secondary: Icon(icon),
      title: Text(label),
      value: on,
      onChanged: (b) async {
        if (b && confirmOn != null) {
          final ok = await confirmOn!(ref);
          if (ok is String && context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(ok)));
          }
          if (ok != true) return;
        }
        await ref.read(actionsProvider).setSetting(keyName, b ? '1' : '0');
      },
    );
  }
}

/// Email + app password, with the steps to create one. Used here and in onboarding.
class GmailForm extends ConsumerStatefulWidget {
  const GmailForm({super.key, required this.onSaved, this.saveLabel = S.save});
  final VoidCallback onSaved;
  final String saveLabel;
  @override
  ConsumerState<GmailForm> createState() => _GmailFormState();
}

class _GmailFormState extends ConsumerState<GmailForm> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  var _busy = false;

  /// Logs in once before saving, so a wrong password is caught here, not at the first pull.
  Future<void> _save() async {
    setState(() => _busy = true);
    final mail = ref.read(mailboxServiceProvider);
    final email = _email.text.trim();
    try {
      await mail.testConnection(email, _password.text);
      await mail.add(label: email, email: email, password: _password.text);
      widget.onSaved();
    } on MailException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ok =
        _email.text.contains('@') &&
        _password.text.replaceAll(' ', '').length >= 16;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(S.addGmail, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        GlassCard(
          radius: AppRadius.tile,
          padding: const EdgeInsets.all(12),
          child: Text(
            S.appPasswordSteps,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _email,
          keyboardType: TextInputType.emailAddress,
          textDirection: TextDirection.ltr,
          autofillHints: const [AutofillHints.email],
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: S.email),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          obscureText: true,
          textDirection: TextDirection.ltr,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: S.appPassword),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: ok && !_busy ? _save : null,
          child: _busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(widget.saveLabel),
        ),
      ],
    );
  }
}

Future<void> showUpdateDialog(
  BuildContext context,
  WidgetRef ref,
  ReleaseInfo r,
) => showDialog<void>(context: context, builder: (_) => _UpdateDialog(r));

class _UpdateDialog extends ConsumerStatefulWidget {
  const _UpdateDialog(this.release);
  final ReleaseInfo release;
  @override
  ConsumerState<_UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends ConsumerState<_UpdateDialog> {
  Stream<double>? _progress;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(S.newVersion(widget.release.version)),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.release.notes),
        if (_progress != null) ...[
          const SizedBox(height: 16),
          StreamBuilder<double>(
            stream: _progress,
            builder: (_, s) => s.hasError
                ? Text(
                    S.error,
                    style: const TextStyle(color: AppColors.negative),
                  )
                : LinearProgressIndicator(value: s.data, minHeight: 6),
          ),
        ],
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(S.close),
      ),
      FilledButton(
        onPressed: _progress != null
            ? null
            : () => setState(
                () => _progress = ref
                    .read(updateServiceProvider)
                    .downloadAndInstall(widget.release)
                    .asBroadcastStream(),
              ),
        child: const Text(S.install),
      ),
    ],
  );
}
