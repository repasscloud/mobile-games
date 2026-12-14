import 'package:flutter/material.dart';

import 'core/services.dart';
import 'main.dart';
import 'ui/intro_screen.dart';
import 'ui/theme.dart';
import 'ui/ui_zoom.dart';

class OrbitGuardApp extends StatefulWidget {
  const OrbitGuardApp({super.key});

  @override
  State<OrbitGuardApp> createState() => _OrbitGuardAppState();
}

class _OrbitGuardAppState extends State<OrbitGuardApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() => applyOrientationPolicy();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        services.audio.pauseAll(false);
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        services.audio.pauseAll(true);
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Orbit Guard',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      builder: (context, child) => UiZoom(child: child!),
      home: const IntroScreen(),
    );
  }
}
