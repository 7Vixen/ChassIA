import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/services/onboarding_service.dart';
import '../providers/auth_provider.dart';
import 'auth/login_screen.dart';
import 'onboarding/onboarding_screen.dart';
import 'shell/main_shell.dart';
import 'splash/splash_screen.dart';

/// Choisit l'écran de départ selon l'état d'authentification et l'onboarding.
class RootGate extends StatefulWidget {
  const RootGate({super.key});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  final OnboardingService _onboardingService = OnboardingService();

  bool _onboardingLoaded = false;
  bool _seenOnboarding = false;

  @override
  void initState() {
    super.initState();
    _loadOnboarding();
  }

  Future<void> _loadOnboarding() async {
    bool seen = false;
    try {
      seen = await _onboardingService.hasSeenOnboarding();
    } catch (_) {
      // Préférences indisponibles : on considère l'onboarding non vu.
    }
    if (!mounted) return;
    setState(() {
      _seenOnboarding = seen;
      _onboardingLoaded = true;
    });
  }

  Future<void> _finishOnboarding() async {
    try {
      await _onboardingService.markSeen();
    } catch (_) {
      // L'onboarding reste utilisable même si la préférence n'est pas écrite.
    }
    if (!mounted) return;
    setState(() => _seenOnboarding = true);
  }

  @override
  Widget build(BuildContext context) {
    final AuthProvider auth = context.watch<AuthProvider>();

    if (!_onboardingLoaded || auth.status == AuthStatus.initializing) {
      return const SplashScreen();
    }

    if (auth.status != AuthStatus.authenticated) {
      if (!_seenOnboarding) {
        return OnboardingScreen(onFinished: _finishOnboarding);
      }
      return const LoginScreen();
    }

    return const MainShell();
  }
}
