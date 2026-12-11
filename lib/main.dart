import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/constants/app_colors.dart';
import 'data/auth/auth_notifier.dart';
import 'data/local/local_database.dart';
import 'data/mock/app_state.dart';
import 'data/repositories/app_repository.dart';
import 'data/repositories/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.primaryBackground,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarDividerColor: AppColors.borderSoft,
    ),
  );

  try {
    final database = await LocalDatabase.open();
    final appRepository = AppRepository(database);
    final authRepository = AuthRepository(database: database);

    final initialState = await appRepository.load();
    final initialAuthState = await authRepository.restore();

    runApp(
      ProviderScope(
        overrides: [
          appRepositoryProvider.overrideWithValue(appRepository),
          authRepositoryProvider.overrideWithValue(authRepository),
          initialAppStateProvider.overrideWithValue(initialState),
          initialAuthStateProvider.overrideWithValue(initialAuthState),
        ],
        child: const MuallimGroupApp(),
      ),
    );
  } catch (error) {
    runApp(_StartupFailureApp(message: error.toString()));
  }
}

class _StartupFailureApp extends StatelessWidget {
  const _StartupFailureApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: AppColors.primaryBackground,
      ),
      home: Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.storage_rounded, size: 52, color: AppColors.primaryGold),
                  const SizedBox(height: 20),
                  const Text(
                    'Muallim Group could not open its local database',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Your data was not modified. Check that the application has '
                    'permission to write to its support folder, then restart.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.secondaryText, height: 1.5),
                  ),
                  const SizedBox(height: 18),
                  SelectableText(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.mutedText, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
