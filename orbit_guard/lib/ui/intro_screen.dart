import 'package:flutter/material.dart';

import 'menu_screen.dart';
import 'theme.dart';

/// RePass Cloud publisher intro. Picks up exactly where the native splash
/// leaves off (the mark, centred, on the brand ink colour), then reveals the
/// full logo and fades into the menu. Tap to skip.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key});

  static const ink = Color(0xFF18141F);

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2300));
  bool _left = false;

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(_next);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage('assets/brand/repasscloud-logo-white.png'), context);
  }

  void _next() {
    if (_left || !mounted) return;
    _left = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      pageBuilder: (_, _, _) => const MenuScreen(),
      transitionDuration: const Duration(milliseconds: 600),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: CurvedAnimation(parent: a, curve: Curves.easeOut), child: child),
    ));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final logoW = (w * 0.72).clamp(220.0, 460.0);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _next,
      child: Scaffold(
        backgroundColor: IntroScreen.ink,
        body: FoldSafe(
          child: Center(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) {
                final t = _c.value;
                // The logo's mark is the left 512/2838 of its width.
                final markInLogo = logoW * 512 / 2838;
                final move = const Interval(0.12, 0.42, curve: Curves.easeInOutCubic).transform(t);
                final size = 130 + (markInLogo - 130) * move;
                final dx = (-logoW / 2 + markInLogo / 2) * move;
                final wordmark = const Interval(0.32, 0.5, curve: Curves.easeOut).transform(t);
                final out = const Interval(0.82, 1.0, curve: Curves.easeIn).transform(t);
                return Opacity(
                  opacity: 1 - out,
                  child: SizedBox(
                    width: logoW,
                    height: 140,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        Opacity(
                          opacity: wordmark,
                          child: Image.asset(
                            'assets/brand/repasscloud-logo-white.png',
                            width: logoW,
                            semanticLabel: 'RePass Cloud',
                          ),
                        ),
                        if (wordmark < 1)
                          Transform.translate(
                            offset: Offset(dx, 0),
                            child: Image.asset('assets/brand/repasscloud-mark.png', width: size, height: size),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
