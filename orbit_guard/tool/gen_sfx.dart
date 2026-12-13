// Generates every sound in assets/audio/ from scratch: oscillators, noise,
// envelopes and filters. Deterministic, so re-running gives the same files.
//
//   dart run tool/gen_sfx.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const sr = 44100;
final _rng = math.Random(1234);

void main() {
  final out = Directory('assets/audio')..createSync(recursive: true);
  final sounds = <String, List<double>>{
    'shoot': shoot(),
    'hit': hit(),
    'deflect': deflect(),
    'rock_break': rockBreak(),
    'explode': explode(0.45),
    'big_explode': bigExplode(),
    'coin': coin(),
    'planet_hit': planetHit(),
    'comet_warn': cometWarn(),
    'comet_launch': cometLaunch(),
    'reverse': reverse(),
    'wave_start': arp([523.25, 659.25, 783.99], 0.09, 0.28, Wave.triangle, 0.85),
    'wave_clear': arp([783.99, 1046.5], 0.08, 0.32, Wave.triangle, 0.8),
    'perfect': perfect(),
    'boss_alarm': bossAlarm(),
    'shockwave': shockwave(),
    'buy': buy(),
    'denied': denied(),
    'click': click(),
    'overrun': overrun(),
    'revive': revive(),
  };
  for (final e in sounds.entries) {
    final f = File('${out.path}/${e.key}.wav');
    f.writeAsBytesSync(wav(normalize(e.value, 0.89), sr));
    stdout.writeln('${f.path}  ${(e.value.length / sr).toStringAsFixed(2)}s');
  }
  final m = music();
  File('${out.path}/music.wav').writeAsBytesSync(wav(normalize(m, 0.8), 22050));
  stdout.writeln('${out.path}/music.wav  ${(m.length / 22050).toStringAsFixed(2)}s');
}

// ------------------------------------------------------------------ basics

enum Wave { sine, square, saw, triangle }

double osc(Wave w, double phase) {
  final p = phase - phase.floorToDouble();
  switch (w) {
    case Wave.sine:
      return math.sin(p * 2 * math.pi);
    case Wave.square:
      return p < 0.5 ? 1 : -1;
    case Wave.saw:
      return 2 * p - 1;
    case Wave.triangle:
      return 1 - 4 * (p - 0.5).abs();
  }
}

List<double> buf(double seconds, [int rate = sr]) => List<double>.filled((seconds * rate).round(), 0);

/// Exponential pitch sweep from f0 to f1 across [dur].
double sweep(double f0, double f1, double t, double dur) => f0 * math.pow(f1 / f0, (t / dur).clamp(0, 1));

/// Attack, then exponential decay.
double env(double t, double attack, double decay) {
  if (t < attack) return t / attack;
  return math.exp(-(t - attack) / decay);
}

/// Adds a tone with a pitch sweep and envelope into [b], starting at [start].
void tone(
  List<double> b, {
  required double f0,
  double? f1,
  required double dur,
  Wave wave = Wave.sine,
  double vol = 1,
  double attack = 0.002,
  double decay = 0.1,
  double start = 0,
  double vibrato = 0,
  double vibratoRate = 6,
  int rate = sr,
}) {
  final s0 = (start * rate).round();
  final n = (dur * rate).round();
  var phase = 0.0;
  for (var i = 0; i < n && s0 + i < b.length; i++) {
    final t = i / rate;
    var f = f1 == null ? f0 : sweep(f0, f1, t, dur);
    if (vibrato > 0) f *= 1 + vibrato * math.sin(2 * math.pi * vibratoRate * t);
    phase += f / rate;
    final fade = i > n - 64 ? (n - i) / 64 : 1.0;
    b[s0 + i] += osc(wave, phase) * env(t, attack, decay) * vol * fade;
  }
}

/// Adds low-passed noise; [cut0] → [cut1] is the filter sweep (0..1).
void noise(
  List<double> b, {
  required double dur,
  double vol = 1,
  double attack = 0.001,
  double decay = 0.1,
  double cut0 = 0.5,
  double? cut1,
  double start = 0,
  bool highpass = false,
  int rate = sr,
}) {
  final s0 = (start * rate).round();
  final n = (dur * rate).round();
  var lp = 0.0;
  for (var i = 0; i < n && s0 + i < b.length; i++) {
    final t = i / rate;
    final c = cut1 == null ? cut0 : cut0 + (cut1 - cut0) * (t / dur);
    final x = _rng.nextDouble() * 2 - 1;
    lp += (x - lp) * c.clamp(0.001, 1);
    final y = highpass ? x - lp : lp;
    final fade = i > n - 64 ? (n - i) / 64 : 1.0;
    b[s0 + i] += y * env(t, attack, decay) * vol * fade;
  }
}

List<double> normalize(List<double> b, double peak) {
  // Soft clip, then scale to the peak.
  final c = [for (final x in b) _tanh(x * 1.2)];
  var m = 0.0;
  for (final x in c) {
    m = math.max(m, x.abs());
  }
  if (m == 0) return c;
  return [for (final x in c) x / m * peak];
}

double _tanh(double x) {
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}

Uint8List wav(List<double> samples, int rate) {
  final data = ByteData(44 + samples.length * 2);
  void str(int o, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(o + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  data.setUint32(4, 36 + samples.length * 2, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little); // PCM
  data.setUint16(22, 1, Endian.little); // mono
  data.setUint32(24, rate, Endian.little);
  data.setUint32(28, rate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  str(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(44 + i * 2, (samples[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}

// ------------------------------------------------------------------ sounds

List<double> shoot() {
  final b = buf(0.09);
  tone(b, f0: 1500, f1: 520, dur: 0.09, wave: Wave.square, vol: 0.35, decay: 0.03);
  tone(b, f0: 900, f1: 300, dur: 0.08, wave: Wave.sine, vol: 0.6, decay: 0.035);
  noise(b, dur: 0.02, vol: 0.2, decay: 0.006, cut0: 0.6);
  return b;
}

List<double> hit() {
  final b = buf(0.08);
  noise(b, dur: 0.07, vol: 0.8, decay: 0.018, cut0: 0.35);
  tone(b, f0: 420, f1: 180, dur: 0.07, vol: 0.6, decay: 0.025);
  return b;
}

List<double> deflect() {
  final b = buf(0.28);
  for (final (f, v) in const [(2250.0, 0.5), (3380.0, 0.35), (5120.0, 0.25), (1460.0, 0.3)]) {
    tone(b, f0: f, dur: 0.28, vol: v, decay: 0.07);
  }
  noise(b, dur: 0.015, vol: 0.4, decay: 0.004, cut0: 0.9);
  return b;
}

List<double> rockBreak() {
  final b = buf(0.3);
  noise(b, dur: 0.3, vol: 1, decay: 0.07, cut0: 0.5, cut1: 0.08);
  tone(b, f0: 150, f1: 55, dur: 0.22, vol: 0.9, decay: 0.07);
  // Gravel crackle.
  for (var i = 0; i < 6; i++) {
    noise(b, dur: 0.02, vol: 0.35, decay: 0.006, cut0: 0.7, start: 0.02 + i * 0.03 + _rng.nextDouble() * 0.02);
  }
  return b;
}

List<double> explode(double len) {
  final b = buf(len + 0.05);
  noise(b, dur: len, vol: 1, decay: len * 0.3, cut0: 0.45, cut1: 0.03);
  tone(b, f0: 110, f1: 38, dur: len, vol: 1, decay: len * 0.28);
  tone(b, f0: 600, f1: 120, dur: 0.12, wave: Wave.square, vol: 0.15, decay: 0.03);
  return b;
}

List<double> bigExplode() {
  final b = buf(1.5);
  noise(b, dur: 1.5, vol: 1, decay: 0.45, cut0: 0.5, cut1: 0.015);
  tone(b, f0: 90, f1: 28, dur: 1.4, vol: 1.1, decay: 0.45);
  noise(b, dur: 0.6, vol: 0.5, decay: 0.15, cut0: 0.2, start: 0.18);
  noise(b, dur: 0.5, vol: 0.4, decay: 0.12, cut0: 0.25, start: 0.4);
  tone(b, f0: 55, f1: 30, dur: 0.8, vol: 0.6, decay: 0.3, start: 0.3);
  return b;
}

List<double> coin() {
  final b = buf(0.22);
  tone(b, f0: 987.77, dur: 0.06, wave: Wave.square, vol: 0.35, decay: 0.05);
  tone(b, f0: 1318.5, dur: 0.16, wave: Wave.square, vol: 0.35, decay: 0.07, start: 0.055);
  tone(b, f0: 2637, dur: 0.16, wave: Wave.sine, vol: 0.2, decay: 0.06, start: 0.055);
  return b;
}

List<double> planetHit() {
  final b = buf(0.55);
  tone(b, f0: 95, f1: 35, dur: 0.5, vol: 1.2, decay: 0.16);
  noise(b, dur: 0.4, vol: 0.9, decay: 0.1, cut0: 0.6, cut1: 0.05);
  tone(b, f0: 300, f1: 140, dur: 0.3, wave: Wave.saw, vol: 0.35, decay: 0.09);
  return b;
}

List<double> cometWarn() {
  final b = buf(0.5);
  for (var i = 0; i < 2; i++) {
    tone(b, f0: 1046.5, dur: 0.1, wave: Wave.square, vol: 0.4, decay: 0.2, start: i * 0.22);
    tone(b, f0: 784, dur: 0.1, wave: Wave.square, vol: 0.4, decay: 0.2, start: i * 0.22 + 0.11);
  }
  return b;
}

List<double> cometLaunch() {
  final b = buf(0.45);
  noise(b, dur: 0.45, vol: 1, attack: 0.03, decay: 0.15, cut0: 0.7, cut1: 0.04);
  tone(b, f0: 1200, f1: 200, dur: 0.4, wave: Wave.saw, vol: 0.18, attack: 0.02, decay: 0.12);
  return b;
}

List<double> reverse() {
  final b = buf(0.16);
  tone(b, f0: 320, f1: 720, dur: 0.14, wave: Wave.triangle, vol: 0.7, attack: 0.01, decay: 0.05);
  noise(b, dur: 0.14, vol: 0.35, attack: 0.03, decay: 0.04, cut0: 0.08, cut1: 0.3);
  return b;
}

List<double> arp(List<double> notes, double step, double tail, Wave w, double vol) {
  final b = buf(step * notes.length + tail + 0.05);
  for (var i = 0; i < notes.length; i++) {
    tone(b, f0: notes[i], dur: tail + 0.05, wave: w, vol: vol, decay: tail * 0.45, start: i * step);
    tone(b, f0: notes[i] * 2, dur: tail, wave: Wave.sine, vol: vol * 0.25, decay: tail * 0.3, start: i * step);
  }
  return b;
}

List<double> perfect() {
  final b = arp([523.25, 659.25, 783.99, 1046.5, 1318.5], 0.07, 0.45, Wave.square, 0.3);
  final s = buf(b.length / sr);
  for (var i = 0; i < 10; i++) {
    tone(s, f0: 2000 + _rng.nextDouble() * 3000, dur: 0.12, vol: 0.12, decay: 0.04, start: 0.2 + i * 0.04);
  }
  for (var i = 0; i < b.length; i++) {
    b[i] += s[i];
  }
  return b;
}

List<double> bossAlarm() {
  final b = buf(1.5);
  for (var i = 0; i < 3; i++) {
    tone(b, f0: 380, f1: 820, dur: 0.24, wave: Wave.square, vol: 0.35, attack: 0.01, decay: 1, start: i * 0.48);
    tone(b, f0: 820, f1: 380, dur: 0.24, wave: Wave.square, vol: 0.35, attack: 0.005, decay: 0.2, start: i * 0.48 + 0.24);
  }
  tone(b, f0: 55, dur: 1.5, wave: Wave.saw, vol: 0.25, attack: 0.1, decay: 0.8);
  return b;
}

List<double> shockwave() {
  final b = buf(0.9);
  tone(b, f0: 70, f1: 32, dur: 0.85, vol: 1.1, decay: 0.3);
  noise(b, dur: 0.85, vol: 0.8, attack: 0.02, decay: 0.25, cut0: 0.03, cut1: 0.5);
  tone(b, f0: 200, f1: 1600, dur: 0.6, wave: Wave.sine, vol: 0.2, attack: 0.05, decay: 0.2);
  return b;
}

List<double> buy() {
  final b = buf(0.5);
  tone(b, f0: 1318.5, dur: 0.08, wave: Wave.square, vol: 0.3, decay: 0.05);
  tone(b, f0: 1760, dur: 0.35, wave: Wave.square, vol: 0.3, decay: 0.12, start: 0.07);
  tone(b, f0: 2637, dur: 0.35, wave: Wave.sine, vol: 0.25, decay: 0.12, start: 0.07);
  noise(b, dur: 0.3, vol: 0.3, decay: 0.08, cut0: 0.9, highpass: true, start: 0.07);
  return b;
}

List<double> denied() {
  final b = buf(0.28);
  tone(b, f0: 165, dur: 0.1, wave: Wave.square, vol: 0.45, decay: 0.3);
  tone(b, f0: 130, dur: 0.12, wave: Wave.square, vol: 0.45, decay: 0.3, start: 0.13);
  return b;
}

List<double> click() {
  final b = buf(0.04);
  tone(b, f0: 1400, f1: 900, dur: 0.035, vol: 0.8, decay: 0.01);
  return b;
}

List<double> overrun() {
  final b = buf(2.0);
  tone(b, f0: 440, f1: 55, dur: 1.6, wave: Wave.saw, vol: 0.4, attack: 0.02, decay: 0.7);
  tone(b, f0: 330, f1: 41, dur: 1.6, wave: Wave.saw, vol: 0.3, attack: 0.02, decay: 0.7);
  final e = bigExplode();
  for (var i = 0; i < e.length && i < b.length; i++) {
    b[i] += e[i] * 0.9;
  }
  return b;
}

List<double> revive() {
  final b = buf(1.1);
  for (final d in const [1.0, 1.006, 0.994]) {
    tone(b, f0: 260 * d, f1: 1040 * d, dur: 0.9, wave: Wave.triangle, vol: 0.35, attack: 0.05, decay: 0.5);
  }
  for (var i = 0; i < 4; i++) {
    tone(b, f0: [523.25, 659.25, 783.99, 1046.5][i], dur: 0.4, wave: Wave.sine, vol: 0.3, decay: 0.15, start: 0.5 + i * 0.08);
  }
  return b;
}

// ------------------------------------------------------------------ music

/// A calm, spacey 8-bar loop: pad, bass, arpeggio, soft drums.
/// Everything wraps around the end, so the loop is seamless.
List<double> music() {
  const rate = 22050;
  const bpm = 96.0;
  const beat = 60 / bpm;
  const bars = 8;
  const len = bars * 4 * beat;
  final n = (len * rate).round();
  final b = List<double>.filled(n, 0);

  // Am, F, C, G, Am, F, G, E  (root, third, fifth as MIDI notes)
  const chords = [
    [57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62],
    [57, 60, 64], [53, 57, 60], [55, 59, 62], [52, 56, 59],
  ];
  double hz(int midi) => 440 * math.pow(2, (midi - 69) / 12).toDouble();

  void add(int start, List<double> s) {
    for (var i = 0; i < s.length; i++) {
      b[(start + i) % n] += s[i];
    }
  }

  List<double> voice(double f, double dur, Wave w, double vol, double attack, double decay, {double detune = 0, double lp = 1}) {
    final s = List<double>.filled((dur * rate).round(), 0);
    var ph1 = 0.0, ph2 = 0.0, y = 0.0;
    for (var i = 0; i < s.length; i++) {
      final t = i / rate;
      ph1 += f / rate;
      ph2 += f * (1 + detune) / rate;
      var x = osc(w, ph1) + (detune > 0 ? osc(w, ph2) : 0);
      y += (x - y) * lp;
      final rel = t > dur - 0.3 ? (dur - t) / 0.3 : 1.0;
      s[i] = y * env(t, attack, decay) * vol * rel.clamp(0, 1);
    }
    return s;
  }

  for (var bar = 0; bar < bars; bar++) {
    final c = chords[bar];
    final barStart = (bar * 4 * beat * rate).round();
    // Pad: detuned saws, filtered, slow attack, overlapping the next bar.
    for (final note in c) {
      add(barStart, voice(hz(note), 4 * beat + 0.6, Wave.saw, 0.07, 0.5, 6, detune: 0.004, lp: 0.06));
    }
    // Bass: root, pulsing eighths.
    for (var e = 0; e < 8; e++) {
      final st = barStart + (e * beat / 2 * rate).round();
      add(st, voice(hz(c[0] - 12), beat / 2, Wave.triangle, e.isEven ? 0.35 : 0.22, 0.005, 0.16));
    }
    // Arpeggio: sixteenths up and down the chord, an octave up.
    const pattern = [0, 1, 2, 1, 0, 2, 1, 2];
    for (var s = 0; s < 16; s++) {
      final note = c[pattern[s % 8]] + 12 + (s >= 8 && s % 4 == 3 ? 12 : 0);
      final st = barStart + (s * beat / 4 * rate).round();
      add(st, voice(hz(note), beat / 2, Wave.triangle, 0.09, 0.003, 0.09));
    }
    // Drums: soft kick on 1 and 3, hat on the off-beats.
    for (var q = 0; q < 4; q++) {
      final st = barStart + (q * beat * rate).round();
      if (q.isEven) {
        final k = List<double>.filled((0.3 * rate).round(), 0);
        tone(k, f0: 120, f1: 42, dur: 0.3, vol: 0.5, decay: 0.09, rate: rate);
        add(st, k);
      }
      final h = List<double>.filled((0.06 * rate).round(), 0);
      noise(h, dur: 0.06, vol: 0.06, decay: 0.015, cut0: 0.9, highpass: true, rate: rate);
      add(st + (beat / 2 * rate).round(), h);
    }
  }
  return b;
}
