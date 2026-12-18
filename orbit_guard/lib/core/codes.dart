/// One-use cheat codes. Only hashes live here, so the codes cannot be read
/// straight out of the app or this repo. Keep the plain list somewhere private.
///
/// To add one, hash four capital letters and paste the result into the table:
///
///   printf 'orbit-guard:CODE' | shasum -a 256
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'skins.dart';

sealed class CodeReward {
  const CodeReward();
}

class CoinReward extends CodeReward {
  const CoinReward(this.coins);
  final int coins;
}

class SkinReward extends CodeReward {
  const SkinReward(this.kind, this.id);
  final SkinKind kind;
  final String id;
}

const codeLength = 4;

const codeRewards = <String, CodeReward>{
  '257715115bfe23dda666a8356afd8856d16fe0f2e615b2622b7ab9215d3f7b0e': CoinReward(500),
  '2c68a4d6b8e3ddd237f1affd42f6f984a75ccb5e8a2cf3a9a407fac83e9bec8a': CoinReward(1000),
  '3f1aaeb87f66c40d1e7a9e7cd4bf81655d6490ea9c2ea55412e3e9e9340cd72b': SkinReward(SkinKind.satellite, 'phantom'),
  '47261ee5a2fe171809dbc7f09e068ecaf5813de8a6b4d53a17567eedadeb9079': CoinReward(1000),
  '47e94d63c92d516cde996e79f02f930aaa7d868f0b5d21968bd5028fc461d048': CoinReward(250),
  '52f110e243c3f43a8944877f5c360136641af90f472bdf7c2539891c0d2e8632': CoinReward(2500),
  '551a07c0bf1890e0ed21fa701f5584da83ea1db70361ed898def41ce42f0849a': CoinReward(250),
  '615ba15aedf06059f119726c1b366a1c57b06895066253823592e6e63a7e0b94': SkinReward(SkinKind.planet, 'aurora'),
  '777a4615cb8e3a9f2cc8eca7ae65e6a9214391c6e1bac00b3ff7767ef09fbacc': CoinReward(500),
  'b6d84140119034c866a74315566ae679ddf89810af9c3d0949e8ba3b6f85895a': CoinReward(250),
};

String hashCodeWord(String code) => sha256.convert(utf8.encode('orbit-guard:${code.trim().toUpperCase()}')).toString();

sealed class CodeResult {
  const CodeResult();
}

class CodeAccepted extends CodeResult {
  const CodeAccepted(this.reward);
  final CodeReward reward;
}

class CodeAlreadyUsed extends CodeResult {
  const CodeAlreadyUsed();
}

class CodeInvalid extends CodeResult {
  const CodeInvalid();
}
