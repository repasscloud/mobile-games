import 'package:flutter/services.dart';

import 'ads.dart';
import 'audio.dart';
import 'save_data.dart';

/// App-wide services, created once in main().
class Services {
  Services({required this.save, required this.audio, required this.ads});

  final SaveService save;
  final AudioService audio;
  final AdService ads;

  static late Services instance;

  void haptic(HapticKind kind) {
    if (!save.data.haptics) return;
    switch (kind) {
      case HapticKind.tick:
        HapticFeedback.selectionClick();
      case HapticKind.light:
        HapticFeedback.lightImpact();
      case HapticKind.medium:
        HapticFeedback.mediumImpact();
      case HapticKind.heavy:
        HapticFeedback.heavyImpact();
    }
  }
}

enum HapticKind { tick, light, medium, heavy }

Services get services => Services.instance;
