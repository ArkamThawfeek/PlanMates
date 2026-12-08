import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../viewmodels/connectivity_viewmodel.dart';
import '../views/widgets/offline_banner.dart';
import 'router/app_router.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

class PlanMatesApp extends ConsumerWidget {
  const PlanMatesApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    ref.watch(syncControllerProvider); // keeps offline sync running

    return MaterialApp.router(
      title: 'PlanMates',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: router,
      builder: (context, child) {
        final offline = ref.watch(isOnlineProvider).value == false;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: AppColors.background,
          ),
          child: ColoredBox(
            color: AppColors.background,
            child: Column(
              children: [
                OfflineBanner(visible: offline),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: offline,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
