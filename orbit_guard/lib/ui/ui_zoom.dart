import 'dart:ui' show DisplayFeature;

import 'package:flutter/material.dart';

/// Scales the whole interface up on large screens (big tablets, open
/// foldables) so menus and buttons keep a sensible physical size instead of
/// floating in empty space. Phones are unchanged.
///
/// It lays the app out at a smaller logical size and scales the result to
/// fill the window, so every screen and dialog grows uniformly. MediaQuery
/// values (size, insets, hinge bounds) are scaled to match.
/// Makes the left and right safe-area insets equal (the larger of the two on
/// both sides), so content stays centred on the whole screen. A folded
/// iPhone Duo reports an 84pt camera inset on one edge only; without this,
/// menus and titles would centre in what is left and sit off the planet.
class SymmetricInsets extends StatelessWidget {
  const SymmetricInsets({super.key, required this.child});

  final Widget child;

  static EdgeInsets even(EdgeInsets e) {
    final side = e.left > e.right ? e.left : e.right;
    return EdgeInsets.fromLTRB(side, e.top, side, e.bottom);
  }

  /// The real safe-area padding above the nearest [SymmetricInsets], for
  /// widgets that must avoid the camera itself rather than mirror it.
  static EdgeInsets rawPaddingOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_RawInsets>()?.padding ?? MediaQuery.paddingOf(context);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return _RawInsets(
      padding: mq.padding,
      child: MediaQuery(
        data: mq.copyWith(padding: even(mq.padding), viewPadding: even(mq.viewPadding)),
        child: child,
      ),
    );
  }
}

class _RawInsets extends InheritedWidget {
  const _RawInsets({required this.padding, required super.child});
  final EdgeInsets padding;

  @override
  bool updateShouldNotify(_RawInsets old) => old.padding != padding;
}

class UiZoom extends StatelessWidget {
  const UiZoom({super.key, required this.child});

  final Widget child;

  static const _referenceShortSide = 720.0;
  static const _maxZoom = 1.45;

  static double factorFor(Size size) => (size.shortestSide / _referenceShortSide).clamp(1.0, _maxZoom);

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final z = factorFor(mq.size);
    if (z <= 1.0) return child;
    Rect scaleRect(Rect r) => Rect.fromLTRB(r.left / z, r.top / z, r.right / z, r.bottom / z);
    final data = mq.copyWith(
      size: mq.size / z,
      devicePixelRatio: mq.devicePixelRatio * z,
      padding: mq.padding / z,
      viewPadding: mq.viewPadding / z,
      viewInsets: mq.viewInsets / z,
      systemGestureInsets: mq.systemGestureInsets / z,
      displayFeatures: [
        for (final f in mq.displayFeatures) DisplayFeature(bounds: scaleRect(f.bounds), type: f.type, state: f.state),
      ],
    );
    return FittedBox(
      fit: BoxFit.fill,
      alignment: Alignment.topLeft,
      child: SizedBox.fromSize(
        size: data.size,
        child: MediaQuery(data: data, child: child),
      ),
    );
  }
}
