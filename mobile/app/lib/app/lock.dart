// App lock (fingerprint or the phone's own PIN) and FLAG_SECURE (SPEC §11).
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings_ar.dart';
import 'providers.dart';

const appLockKey = 'app_lock';
const flagSecureKey = 'flag_secure';

/// Locks again only after this long in the background, so a file picker or the
/// share sheet does not ask for the fingerprint each time.
const relockAfter = Duration(seconds: 60);

abstract interface class Authenticator {
  /// The phone has a fingerprint or a screen lock the app can ask for.
  Future<bool> supported();
  Future<bool> authenticate();
}

class DeviceAuthenticator implements Authenticator {
  final _auth = LocalAuthentication();

  @override
  Future<bool> supported() async {
    try {
      return await _auth.isDeviceSupported();
    } on Exception {
      return false;
    }
  }

  @override
  Future<bool> authenticate() async {
    try {
      return await _auth.authenticate(
        localizedReason: S.unlockReason,
        persistAcrossBackgrounding: true,
      );
    } on Exception {
      return false;
    }
  }
}

final authenticatorProvider = Provider<Authenticator>(
  (_) => DeviceAuthenticator(),
);

const _window = MethodChannel('ppfeez/window');

/// No screenshots and a blank card in recent apps while [on].
Future<void> setSecureWindow(bool on) =>
    _window.invokeMethod<void>('secure', on).catchError((_) {});

/// Covers the app until the owner unlocks it, at start and after [relockAfter]
/// in the background. Off unless the `app_lock` setting is '1'.
class AppLock extends ConsumerStatefulWidget {
  const AppLock({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<AppLock> createState() => _AppLockState();
}

class _AppLockState extends ConsumerState<AppLock> with WidgetsBindingObserver {
  /// Decided once, when the setting first loads: turning the lock on later does
  /// not lock the app there and then.
  bool? _locked;
  var _busy = false;
  DateTime? _leftAt;

  bool get _enabled => ref.read(settingProvider(appLockKey)).value == '1';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_busy) return; // the system prompt itself pauses the app
    if (state == AppLifecycleState.paused) _leftAt = clock.now();
    if (state == AppLifecycleState.resumed && _leftAt != null) {
      if (_enabled && clock.now().difference(_leftAt!) > relockAfter) {
        setState(() => _locked = true);
        _unlock();
      }
      _leftAt = null;
    }
  }

  Future<void> _unlock() async {
    if (_busy) return;
    _busy = true;
    final auth = ref.read(authenticatorProvider);
    // No fingerprint or screen lock on the phone (removed, or a backup brought the
    // setting to a new phone): nothing can unlock, so do not lock the owner out.
    final ok = !await auth.supported() || await auth.authenticate();
    _busy = false;
    if (ok && mounted) setState(() => _locked = false);
  }

  @override
  Widget build(BuildContext context) {
    final setting = ref.watch(settingProvider(appLockKey));
    if (setting.isLoading) return const ColoredBox(color: Colors.black);
    if (_locked == null) {
      _locked = setting.value == '1';
      if (_locked!) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
      }
    }
    final locked = setting.value == '1' && _locked!;
    // The app stays mounted under the lock, so a half-filled form survives it.
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: locked, child: widget.child),
        if (locked) _lockScreen(context),
      ],
    );
  }

  Widget _lockScreen(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.lock, size: 48),
          const SizedBox(height: 16),
          Text(S.appTitle, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _unlock,
            icon: const Icon(LucideIcons.fingerprint),
            label: const Text(S.unlock),
          ),
        ],
      ),
    ),
  );
}
