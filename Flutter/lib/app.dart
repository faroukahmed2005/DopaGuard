import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/di/app_services.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/ui/onboarding_flow.dart';
import 'features/settings/cubit/settings_cubit.dart';
import 'features/settings/data/device_repository.dart';

class DopaGuardApp extends StatefulWidget {
  const DopaGuardApp({super.key, required this.services});
  final AppServices services;

  @override
  State<DopaGuardApp> createState() => _DopaGuardAppState();
}

class _DopaGuardAppState extends State<DopaGuardApp> {
  late final GoRouter _router = buildRouter();
  StreamSubscription<String>? _routes;

  @override
  void initState() {
    super.initState();
    _routes = widget.services.platform.routes.listen((r) {
      if (widget.services.store.onboarded) _router.go(r);
    });
  }

  @override
  void dispose() {
    _routes?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: widget.services,
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => SettingsCubit(widget.services.device, widget.services.plan, widget.services.connection)),
          onboardingProvider(widget.services),
        ],

        child: BlocListener<SettingsCubit, DeviceSettings>(
          listener: (_, s) => widget.services.pushNativeConfig(s),
          child: BlocSelector<SettingsCubit, DeviceSettings, ThemeMode>(
            selector: (s) => s.theme,
            builder: (context, mode) => MaterialApp.router(
              title: 'DopaGuard',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light(),
              darkTheme: AppTheme.dark(),
              themeMode: mode,
              routerConfig: _router,
            ),
          ),
        ),
      ),
    );
  }
}
