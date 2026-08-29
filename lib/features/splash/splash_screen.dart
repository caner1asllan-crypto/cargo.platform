import 'dart:async';

import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _timer = Timer(const Duration(milliseconds: 1450), _completeSplash);
  }

  Future<void> _completeSplash() async {
    var introSeen = false;
    try {
      final preferences = await SharedPreferences.getInstance();
      introSeen = preferences.getBool('cargo_intro_seen') ?? false;
    } catch (_) {
      // Platform storage may be unavailable in isolated widget tests. The safe
      // default preserves the complete first-install experience.
    }
    if (mounted) context.go(introSeen ? '/map' : '/intro');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: SafeArea(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Center(
              child: Semantics(
                image: true,
                label: 'CarGo',
                child: FadeTransition(
                  opacity: _fade,
                  child: Hero(
                    tag: 'cargo-logo',
                    child: Image.asset(
                      'assets/branding/cargo_logo.png',
                      width: 260,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
              ),
            ),
            const Positioned(
              bottom: 34,
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.accent,
                  backgroundColor: Color(0x3345E0B0),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
