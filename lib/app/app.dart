import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

import '../core/services/connectivity_service.dart';
import 'app_router.dart';
import 'app_theme.dart';

class FieldSyncApp extends StatefulWidget {
  const FieldSyncApp({super.key, required this.services});
  final GetIt services;

  @override
  State<FieldSyncApp> createState() => _FieldSyncAppState();
}

class _FieldSyncAppState extends State<FieldSyncApp> {
  late final _router = createRouter(widget.services);
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    final monitor = widget.services<ConnectivityService>();
    monitor.start();
    _lifecycle = AppLifecycleListener(onResume: monitor.refresh);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _router.dispose();
    unawaited(widget.services.reset());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'FieldSync',
    debugShowCheckedModeBanner: false,
    theme: appTheme,
    routerConfig: _router,
  );
}
