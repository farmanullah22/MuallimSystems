import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'data/auth/auth_notifier.dart';
import 'data/models/auth_models.dart';

class MuallimGroupApp extends ConsumerStatefulWidget {
  const MuallimGroupApp({super.key});

  @override
  ConsumerState<MuallimGroupApp> createState() => _MuallimGroupAppState();
}

class _MuallimGroupAppState extends ConsumerState<MuallimGroupApp> {
  late final GoRouter _router = createRouter(ref);

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authStateProvider, (previous, next) {
      _router.refresh();
    });
    return MaterialApp.router(
      title: 'Muallim Group',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: _router,
    );
  }
}
