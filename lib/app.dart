import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'providers/repository_providers.dart';
import 'ui/router.dart';

class DesApp extends ConsumerStatefulWidget {
  const DesApp({super.key});

  @override
  ConsumerState<DesApp> createState() => _DesAppState();
}

class _DesAppState extends ConsumerState<DesApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(syncServiceProvider).syncPricingRules();
    });
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: '定制家具设计报价',
      theme: AppTheme.light,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
