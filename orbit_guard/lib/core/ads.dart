/// Rewarded-ad seam. The real ad network plugs in behind [AdService] later;
/// for now [StubAdService] grants the reward after a short fake delay.
library;

abstract class AdService {
  /// Shows a rewarded ad. Completes with true when the reward was earned.
  Future<bool> showRewarded(String placement);

  bool get isReady;
}

class StubAdService implements AdService {
  @override
  bool get isReady => true;

  @override
  Future<bool> showRewarded(String placement) async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return true;
  }
}
