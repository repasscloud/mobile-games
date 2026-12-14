import 'dart:ui' show DisplayFeature;

import 'package:flutter/material.dart';

/// Scales the whole interface up on large screens (big tablets, open
/// foldables) so menus and buttons keep a sensible physical size instead of
/// floating in empty space. Phones are unchanged.
///
/// It lays the app out at a smaller logical size and scales the result to
/// fill the window, so every screen and dialog grows uniformly. MediaQuery
/// values (size, insets, hinge bounds) are scaled to match.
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
