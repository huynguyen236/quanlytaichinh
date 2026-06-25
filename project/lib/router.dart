import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'providers/app_providers.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/fund_detail_screen.dart';
import 'screens/report_screen.dart';
import 'screens/create_group_screen.dart';
import 'screens/group_shell.dart';
import 'screens/home_screen.dart';
import 'screens/lucky_wheel_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/splash_screen.dart';

/// GoRouter của app. Tạo một lần, dùng auth repo làm refreshListenable.
final routerProvider = Provider<GoRouter>((ref) {
  final auth = ref.read(authRepositoryProvider);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: auth,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      // Splash tự điều hướng.
      if (loc == '/') return null;
      final loggedIn = auth.hasToken;
      final authPage = loc == '/login' || loc == '/register';
      if (!loggedIn && !authPage) return '/login';
      if (loggedIn && authPage) return '/home';
      return null;
    },
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      // Trang chủ: danh sách nhóm (hub độc lập, không có bottom-nav).
      GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
      GoRoute(path: '/create-group', builder: (_, _) => const CreateGroupScreen()),
      GoRoute(path: '/lucky-wheel', builder: (_, _) => const LuckyWheelScreen()),
      GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen()),
      // Không gian của MỘT nhóm: nhóm nằm trong route (/group/:gid).
      // GroupShell có bottom-nav riêng (Tổng quan / Quỹ / Quản lý) của nhóm này.
      GoRoute(
        path: '/group/:gid',
        builder: (_, state) =>
            GroupShell(groupId: state.pathParameters['gid']!),
        routes: [
          GoRoute(path: 'detail', builder: (_, _) => const FundDetailScreen()),
          GoRoute(path: 'report', builder: (_, _) => const ReportScreen()),
        ],
      ),
    ],
  );
});
