import 'package:go_router/go_router.dart';

import '../ui/screens/account_screen.dart';
import '../ui/screens/customers_screen.dart';
import '../ui/screens/file_screen.dart';
import '../ui/screens/files_screen.dart';
import '../ui/screens/home_screen.dart';
import '../ui/screens/onboarding_screen.dart';
import '../ui/screens/payment_screen.dart';
import '../ui/screens/shell.dart';
import '../ui/screens/transfers_screen.dart';
import '../ui/screens/txn_screen.dart';

GoRouter buildRouter({required bool onboarded}) => GoRouter(
  initialLocation: onboarded ? '/' : '/welcome',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => ShellScreen(shell),
      branches: [
        for (final (path, screen) in const [
          ('/', HomeScreen()),
          ('/transfers', TransfersScreen()),
          ('/files', FilesScreen()),
          ('/account', AccountScreen()),
        ])
          StatefulShellBranch(
            routes: [GoRoute(path: path, builder: (_, _) => screen)],
          ),
      ],
    ),
    GoRoute(path: '/welcome', builder: (_, _) => const OnboardingScreen()),
    GoRoute(
      path: '/txn/:id',
      builder: (_, s) => TxnScreen(int.parse(s.pathParameters['id']!)),
    ),
    GoRoute(
      path: '/file/:id',
      builder: (_, s) => FileScreen(int.parse(s.pathParameters['id']!)),
    ),
    GoRoute(
      path: '/payment',
      builder: (_, s) => PaymentScreen(
        fileId: int.tryParse(s.uri.queryParameters['file'] ?? ''),
      ),
    ),
    GoRoute(path: '/customers', builder: (_, _) => const CustomersScreen()),
  ],
);
