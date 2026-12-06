import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/di/app_services.dart';
import '../../../core/platform/platform_service.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import 'dg_mark.dart';

/// Screen 1: logo, then routing (file 05 §1).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _route();
  }

  Future<void> _route() async {
    final s = context.read<AppServices>();
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    final String next;
    if (s.store.deviceId == null || !s.store.onboarded) {
      next = Routes.welcome;
    } else {
      final perms = await s.platform.permissionStatus();
      final allGranted = perms.length == AppPermission.values.length && perms.values.every((v) => v);
      if (allGranted) {
        await s.startNative();
        // Opened by a lock or a notification → go straight there.
        next = await s.platform.initialRoute() ?? Routes.home;
      } else {
        next = Routes.permissions;
      }
    }
    if (mounted) context.go(next);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.dg;
    return Scaffold(
      backgroundColor: c.bg,
      body: Stack(children: [
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            DgMark(size: 96, color: c.primary),
            const SizedBox(height: 20),
            Text('DopaGuard', style: DgText.display(color: c.text)),
            const SizedBox(height: 40),
          ]),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 56,
          child: Column(children: [
            SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: c.primary, backgroundColor: c.line)),
            const SizedBox(height: 16),
            Text('Less scrolling. More you.', style: DgText.body(color: c.muted)),
          ]),
        ),
      ]),
    );
  }
}
