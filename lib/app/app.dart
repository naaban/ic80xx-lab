import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/storage/app_settings_provider.dart';
import '../ui_kit/theme/app_theme.dart';
import 'router.dart';

class Ic80xxLabApp extends ConsumerStatefulWidget {
  const Ic80xxLabApp({super.key, this.router});

  final GoRouter? router;

  @override
  ConsumerState<Ic80xxLabApp> createState() => _Ic80xxLabAppState();
}

class _Ic80xxLabAppState extends ConsumerState<Ic80xxLabApp> {
  late final GoRouter _router = widget.router ?? AppRouter.createRouter();

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    return MaterialApp.router(
      title: '80xx IC Lab',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: settings.themeMode,
      routerConfig: _router,
    );
  }
}
