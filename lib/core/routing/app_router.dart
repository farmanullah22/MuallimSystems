import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/auth/auth_notifier.dart';
import '../../features/authentication/screens/splash_screen.dart';
import '../../features/authentication/screens/welcome_screen.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/authentication/screens/forgot_password_screen.dart';
import '../../features/authentication/screens/reset_password_screen.dart';
import '../../features/authentication/screens/biometric_screen.dart';
import '../../features/authentication/screens/setup_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/personal/screens/personal_dashboard_screen.dart';
import '../../features/personal/screens/expense_history_screen.dart';
import '../../features/personal/screens/add_transaction_screen.dart';
import '../../features/personal/screens/transaction_details_screen.dart';
import '../../features/personal/screens/categories_screen.dart';
import '../../features/personal/screens/budget_screen.dart';
import '../../features/personal/screens/personal_reports_screen.dart';
import '../../features/system/screens/system_dashboard_screen.dart';
import '../../features/system/employees/screens/employee_list_screen.dart';
import '../../features/system/employees/screens/add_employee_screen.dart';
import '../../features/system/employees/screens/employee_details_screen.dart';
import '../../features/system/payroll/screens/payroll_dashboard_screen.dart';
import '../../features/system/payroll/screens/payroll_generator_screen.dart';
import '../../features/system/payroll/screens/payroll_processing_screen.dart';
import '../../features/system/payroll/screens/payroll_review_screen.dart';
import '../../features/system/payroll/screens/payroll_details_screen.dart';
import '../../features/system/payroll/screens/salary_slip_screen.dart';
import '../../features/system/expenses/screens/company_expenses_screen.dart';
import '../../features/system/documents/screens/documents_screen.dart';
import '../../features/system/screens/system_reports_screen.dart';
import '../../features/trading/screens/trading_dashboard_screen.dart';
import '../../features/trading/cars/screens/car_inventory_screen.dart';
import '../../features/trading/cars/screens/add_car_screen.dart';
import '../../features/trading/cars/screens/car_details_screen.dart';
import '../../features/trading/expenses/screens/vehicle_expenses_screen.dart';
import '../../features/trading/containers/screens/container_management_screen.dart';
import '../../features/trading/containers/screens/add_container_screen.dart';
import '../../features/trading/containers/screens/container_details_screen.dart';
import '../../features/trading/containers/screens/container_tracking_screen.dart';
import '../../features/trading/screens/trading_reports_screen.dart';
import '../../features/reports/screens/reports_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/settings/screens/profile_screen.dart';
import '../../features/settings/screens/business_info_screen.dart';
import '../../features/settings/screens/currency_settings_screen.dart';
import '../../features/settings/screens/exchange_rate_screen.dart';
import '../../features/settings/screens/notification_settings_screen.dart';
import '../../features/settings/screens/security_settings_screen.dart';
import '../../features/settings/screens/biometric_settings_screen.dart';
import '../../features/settings/screens/backup_restore_screen.dart';
import '../../features/settings/screens/export_data_screen.dart';
import '../../features/settings/screens/about_screen.dart';
import '../../features/settings/screens/help_support_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';

class AppRoutes {
  static const splash = '/';
  static const welcome = '/welcome';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const resetPassword = '/reset-password';
  static const biometric = '/biometric';
  static const setup = '/setup';
  static const home = '/home';
  static const personal = '/personal';
  static const system = '/system';
  static const trading = '/trading';
  static const more = '/more';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

GoRouter createRouter(WidgetRef ref) {
  final publicRoutes = <String>{
    AppRoutes.splash,
    AppRoutes.welcome,
    AppRoutes.login,
    AppRoutes.forgotPassword,
    AppRoutes.resetPassword,
    AppRoutes.biometric,
    AppRoutes.setup,
  };

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: AppRoutes.splash,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final location = state.matchedLocation;

      // The animated splash always decides where to go once it finishes.
      if (location == AppRoutes.splash) return null;

      if (auth.needsSetup) {
        if (location == AppRoutes.setup) return null;
        if (location == AppRoutes.welcome) return null;
        return AppRoutes.setup;
      }

      if (!auth.isAuthenticated) {
        if (location == AppRoutes.setup) return AppRoutes.login;
        if (publicRoutes.contains(location)) return null;
        return AppRoutes.login;
      }

      // Authenticated users never need the auth screens.
      if (publicRoutes.contains(location)) return auth.activePortal.route;
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(path: AppRoutes.welcome, builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(path: AppRoutes.forgotPassword, builder: (_, _) => const ForgotPasswordScreen()),
      GoRoute(path: AppRoutes.resetPassword, builder: (_, _) => const ResetPasswordScreen()),
      GoRoute(path: AppRoutes.biometric, builder: (_, _) => const BiometricScreen()),
      GoRoute(path: AppRoutes.setup, builder: (_, _) => const SetupScreen()),
      GoRoute(path: '/notifications', builder: (_, _) => const NotificationsScreen()),
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) => AppShell(location: state.uri.toString(), child: child),
        routes: [
          GoRoute(path: AppRoutes.home, pageBuilder: (_, _) => const NoTransitionPage(child: DashboardScreen())),
          GoRoute(path: AppRoutes.personal, pageBuilder: (_, _) => const NoTransitionPage(child: PersonalDashboardScreen()), routes: [
            GoRoute(path: 'history', builder: (_, _) => const ExpenseHistoryScreen()),
            GoRoute(path: 'add', builder: (_, state) => AddTransactionScreen(initialType: state.uri.queryParameters['type'], transactionId: state.uri.queryParameters['id'])),
            GoRoute(path: 'transaction/:id', builder: (_, state) => TransactionDetailsScreen(transactionId: state.pathParameters['id']!)),
            GoRoute(path: 'categories', builder: (_, _) => const CategoriesScreen()),
            GoRoute(path: 'budget', builder: (_, _) => const BudgetScreen()),
            GoRoute(path: 'reports', builder: (_, _) => const PersonalReportsScreen()),
          ]),
          GoRoute(path: AppRoutes.system, pageBuilder: (_, _) => const NoTransitionPage(child: SystemDashboardScreen()), routes: [
            GoRoute(path: 'employees', builder: (_, _) => const EmployeeListScreen()),
            GoRoute(path: 'employees/add', builder: (_, state) => AddEmployeeScreen(employeeId: state.uri.queryParameters['id'])),
            GoRoute(path: 'employees/:id', builder: (_, state) => EmployeeDetailsScreen(employeeId: state.pathParameters['id']!)),
            GoRoute(path: 'payroll', builder: (_, _) => const PayrollDashboardScreen()),
            GoRoute(path: 'payroll/generate', builder: (_, _) => const PayrollGeneratorScreen()),
            GoRoute(path: 'payroll/processing', builder: (_, state) => PayrollProcessingScreen(fileName: state.uri.queryParameters['file'] ?? 'Payroll.pdf')),
            GoRoute(path: 'payroll/review', builder: (_, _) => const PayrollReviewScreen()),
            GoRoute(path: 'payroll/:id', builder: (_, state) => PayrollDetailsScreen(payrollId: state.pathParameters['id']!)),
            GoRoute(path: 'payroll/:id/slip/:employeeId', builder: (_, state) => SalarySlipScreen(payrollId: state.pathParameters['id']!, employeeId: state.pathParameters['employeeId']!)),
            GoRoute(path: 'expenses', builder: (_, _) => const CompanyExpensesScreen()),
            GoRoute(path: 'documents', builder: (_, _) => const DocumentsScreen()),
            GoRoute(path: 'reports', builder: (_, _) => const SystemReportsScreen()),
          ]),
          GoRoute(path: AppRoutes.trading, pageBuilder: (_, _) => const NoTransitionPage(child: TradingDashboardScreen()), routes: [
            GoRoute(path: 'cars', builder: (_, _) => const CarInventoryScreen()),
            GoRoute(path: 'cars/add', builder: (_, state) => AddCarScreen(carId: state.uri.queryParameters['id'])),
            GoRoute(path: 'cars/:id', builder: (_, state) => CarDetailsScreen(carId: state.pathParameters['id']!)),
            GoRoute(path: 'cars/:id/expenses', builder: (_, state) => VehicleExpensesScreen(carId: state.pathParameters['id']!)),
            GoRoute(path: 'containers', builder: (_, _) => const ContainerManagementScreen()),
            GoRoute(path: 'containers/add', builder: (_, state) => AddContainerScreen(containerId: state.uri.queryParameters['id'])),
            GoRoute(path: 'containers/:id', builder: (_, state) => ContainerDetailsScreen(containerId: state.pathParameters['id']!)),
            GoRoute(path: 'containers/:id/tracking', builder: (_, state) => ContainerTrackingScreen(containerId: state.pathParameters['id']!)),
            GoRoute(path: 'reports', builder: (_, _) => const TradingReportsScreen()),
          ]),
          GoRoute(path: AppRoutes.more, pageBuilder: (_, _) => const NoTransitionPage(child: SettingsScreen()), routes: [
            GoRoute(path: 'profile', builder: (_, _) => const ProfileScreen()),
            GoRoute(path: 'business', builder: (_, _) => const BusinessInfoScreen()),
            GoRoute(path: 'currency', builder: (_, _) => const CurrencySettingsScreen()),
            GoRoute(path: 'exchange-rates', builder: (_, _) => const ExchangeRateScreen()),
            GoRoute(path: 'notifications', builder: (_, _) => const NotificationSettingsScreen()),
            GoRoute(path: 'security', builder: (_, _) => const SecuritySettingsScreen()),
            GoRoute(path: 'biometric', builder: (_, _) => const BiometricSettingsScreen()),
            GoRoute(path: 'backup', builder: (_, _) => const BackupRestoreScreen()),
            GoRoute(path: 'export', builder: (_, _) => const ExportDataScreen()),
            GoRoute(path: 'about', builder: (_, _) => const AboutScreen()),
            GoRoute(path: 'help', builder: (_, _) => const HelpSupportScreen()),
            GoRoute(path: 'reports', builder: (_, _) => const ReportsScreen()),
          ]),
        ],
      ),
    ],
  );
}
