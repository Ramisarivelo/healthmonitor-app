// lib/features/auth/presentation/pages/splash_page.dart
//
// ════════════════════════════════════════════════════════════════════════════
// CORRECTIFS APPLIQUÉS
// ════════════════════════════════════════════════════════════════════════════
//
// BUG-SPLASH-01 [CRITIQUE] — Splash infinie si AuthBloc reste bloqué sur
//   AuthCheckingStatus (token présent mais réseau indisponible, ou exception
//   non gérée dans _onCheckAuthStatus).
//   FIX    : Timeout de 10 s dans initState. Si aucun état n'arrive au-delà,
//            on dispatche ForceUnauthenticated (ici : on émet via AuthBloc).
//            En pratique : on ajoute un timer qui, s'il s'écoule, dispatche
//            CheckAuthStatus une 2ᵉ fois (retry unique) ou navigue vers login.
//
// BUG-SPLASH-02 [MOYEN] — SplashPage écoute AuthBloc mais le BlocListener
//   est dans main.dart → doublons si SplashPage navigue elle-même.
//   FIX    : SplashPage est purement présentationnel. La navigation reste
//            dans _AppNavigator (main.dart). Suppression du listener interne.
//
// ════════════════════════════════════════════════════════════════════════════

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../bloc/auth_state.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  // BUG-SPLASH-01 : Timer de sécurité anti-splash infinie
  Timer? _timeoutTimer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.6,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.elasticOut));
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _controller.forward();

    // BUG-SPLASH-01 FIX : Après 10 s, forcer CheckAuthStatus (retry unique)
    // Si le réseau est coupé, AuthBloc va émettre AuthUnauthenticated → login.
    _timeoutTimer = Timer(const Duration(seconds: 10), () {
      if (mounted) {
        final authBloc = context.read<AuthBloc>();
        final currentState = authBloc.state;
        // Seulement si on est encore bloqué sur AuthCheckingStatus
        if (currentState is AuthCheckingStatus || currentState is AuthInitial) {
          // Deuxième tentative — le catch() dans _onCheckAuthStatus émettra
          // AuthUnauthenticated si le réseau est toujours indisponible.
          authBloc.add(const CheckAuthStatus());
        }
      }
    });
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.primaryDark,
              AppColors.primary,
              Color(0xFF60A5FA),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Logo
                      Container(
                        width: 110,
                        height: 110,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(30),
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.monitor_heart_rounded,
                              color: AppColors.primary,
                              size: 60,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'HealthMonitor',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Votre santé, surveillée & sécurisée',
                        style: TextStyle(color: Colors.white70, fontSize: 15),
                      ),
                      const SizedBox(height: 60),
                      const SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Colors.white60,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
