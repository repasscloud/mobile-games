// Draws the Orbit Guard app icon (planet, orbit, satellite) and the splash
// images, using a tiny supersampled scene rasteriser. Writes:
//   assets/icon/icon.png             1024² full icon (iOS, legacy Android)
//   assets/icon/icon_foreground.png  1024² adaptive-icon foreground
//   assets/brand/repasscloud-mark-splash.png / -android12.png  (from the RePass mark)
//
//   dart run tool/gen_icon.dart
import 'dart:io';
import 'dart:math' as math;

import 'package:image/image.dart' as img;

typedef Rgba = List<double>; // r, g, b, a in 0..1

Rgba hex(int c, [double a = 1]) => [((c >> 16) & 255) / 255, ((c >> 8) & 255) / 255, (c & 255) / 255, a];

Rgba mix(Rgba a, Rgba b, double t) => [
      a[0] + (b[0] - a[0]) * t,
      a[1] + (b[1] - a[1]) * t,
      a[2] + (b[2] - a[2]) * t,
      a[3] + (b[3] - a[3]) * t,
    ];

/// Source-over blend of [top] onto [dst] in place.
void over(Rgba dst, Rgba top) {
  final a = top[3];
  if (a <= 0) return;
  final outA = a + dst[3] * (1 - a);
  for (var i = 0; i < 3; i++) {
    dst[i] = outA == 0 ? 0 : (top[i] * a + dst[i] * dst[3] * (1 - a)) / outA;
  }
  dst[3] = outA;
}

double smooth(double e0, double e1, double x) {
  final t = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double angDiff(double a, double b) {
  var d = (a - b) % (2 * math.pi);
  if (d > math.pi) d -= 2 * math.pi;
  return d;
}

bool inPoly(double x, double y, List<List<double>> p) {
  var c = false;
  for (var i = 0, j = p.length - 1; i < p.length; j = i++) {
    if ((p[i][1] > y) != (p[j][1] > y) &&
        x < (p[j][0] - p[i][0]) * (y - p[i][1]) / (p[j][1] - p[i][1]) + p[i][0]) {
      c = !c;
    }
  }
  return c;
}

class Scene {
  Scene({required this.background, this.scale = 1});
  final bool background;
  final double scale;

  final rng = math.Random(11);
  late final stars = [
    for (var i = 0; i < 70; i++) [rng.nextDouble(), rng.nextDouble(), 0.002 + rng.nextDouble() * 0.004, 0.3 + rng.nextDouble() * 0.6],
  ];

  static const cx = 0.5, cy = 0.5;
  static const planetR = 0.205;
  static const orbitR = 0.355;
  static const satAngle = -0.72; // radians, upper right

  // Continents: unions of circles in planet-local unit coords.
  static const land = [
    [-0.45, -0.35, 0.28], [-0.25, -0.45, 0.22], [-0.6, -0.1, 0.18],
    [0.35, 0.1, 0.25], [0.5, 0.3, 0.2], [0.2, 0.35, 0.16],
    [-0.15, 0.55, 0.17], [0.05, 0.62, 0.12],
  ];

  Rgba sample(double u, double v) {
    final out = <double>[0, 0, 0, 0];
    // Undo the foreground scale around the centre.
    final x = cx + (u - cx) / scale;
    final y = cy + (v - cy) / scale;

    if (background) {
      final d = math.sqrt(math.pow(u - 0.5, 2) + math.pow(v - 0.42, 2));
      final bg = d < 0.45
          ? mix(hex(0x1E2A5E), hex(0x0E1430), d / 0.45)
          : mix(hex(0x0E1430), hex(0x060814), ((d - 0.45) / 0.35).clamp(0, 1));
      over(out, bg);
      for (final s in stars) {
        final sd = math.sqrt(math.pow(u - s[0], 2) + math.pow(v - s[1], 2));
        if (sd < s[2]) over(out, hex(0xDCE4FF, s[3] * (1 - sd / s[2])));
      }
    }

    final dx = x - cx, dy = y - cy;
    final r = math.sqrt(dx * dx + dy * dy);
    final ang = math.atan2(dy, dx);

    // Atmosphere glow.
    if (r < planetR * 1.6) {
      final g = 1 - smooth(planetR * 0.95, planetR * 1.6, r);
      over(out, hex(0x6FB3FF, 0.45 * g));
    }

    // Dashed orbit.
    final orbitW = 0.0085;
    if ((r - orbitR).abs() < orbitW) {
      final dash = ((ang + math.pi) / (2 * math.pi) * 30) % 1;
      if (dash < 0.55 && angDiff(ang, satAngle).abs() > 0.2) {
        over(out, hex(0x8A90C8, 0.75 * (1 - smooth(orbitW * 0.6, orbitW, (r - orbitR).abs()))));
      }
    }

    // Direction arrow along the orbit, behind the satellite.
    const arrowFrom = satAngle + 0.3, arrowTo = satAngle + 0.95;
    if ((r - orbitR).abs() < 0.013 && angDiff(ang, arrowFrom) > 0 && angDiff(ang, arrowTo) < 0) {
      over(out, hex(0xFFD23F));
    }
    List<double> pol(double rr, double a) => [cx + math.cos(a) * rr, cy + math.sin(a) * rr];
    if (inPoly(x, y, [pol(orbitR, arrowTo + 0.16), pol(orbitR + 0.04, arrowTo - 0.01), pol(orbitR - 0.04, arrowTo - 0.01)])) {
      over(out, hex(0xFFD23F));
    }

    // Planet.
    if (r < planetR + 0.002) {
      final edge = 1 - smooth(planetR - 0.002, planetR + 0.002, r);
      final lx = dx + planetR * 0.4, ly = dy + planetR * 0.45;
      final lightD = math.sqrt(lx * lx + ly * ly) / (planetR * 2);
      var c = lightD < 0.5 ? mix(hex(0x5A9BEE), hex(0x3B7DDD), lightD / 0.5) : mix(hex(0x3B7DDD), hex(0x1F4E9C), (lightD - 0.5) / 0.5);
      final px = dx / planetR, py = dy / planetR;
      for (final l in land) {
        final ld = math.sqrt(math.pow(px - l[0], 2) + math.pow(py - l[1], 2));
        if (ld < l[2]) {
          c = mix(c, hex(0x7ED38A), smooth(l[2], l[2] - 0.03, ld));
        }
      }
      if (math.pow(px / 0.5, 2) + math.pow((py + 0.98) / 0.16, 2) < 1) c = mix(c, hex(0xF4FBFF), 0.85);
      final shade = smooth(0.45, 1.0, lightD) * 0.5;
      c = mix(c, hex(0x050817), shade);
      c[3] = edge;
      over(out, c);
    }

    // HP ring.
    const ringR = planetR + 0.035;
    if ((r - ringR).abs() < 0.011) {
      final a = (ang + math.pi / 2) % (2 * math.pi);
      if (a < 2 * math.pi * 0.82) {
        over(out, hex(0x7ED38A, 1 - smooth(0.008, 0.011, (r - ringR).abs())));
      } else {
        over(out, hex(0xFFFFFF, 0.15));
      }
    }

    _satellite(out, x, y);
    return out;
  }

  void _satellite(Rgba out, double x, double y) {
    final sx = cx + math.cos(satAngle) * orbitR;
    final sy = cy + math.sin(satAngle) * orbitR;
    // Local coords: +lx outward, ly tangent.
    final c = math.cos(-satAngle), s = math.sin(-satAngle);
    final ox = x - sx, oy = y - sy;
    final lx = ox * c - oy * s;
    final ly = ox * s + oy * c;
    const k = 0.0021; // world units per satellite unit (satellite drawn ~1.8x game size)

    // Bullet streaks outward.
    for (final off in const [62.0, 118.0]) {
      final bx = lx / k - off;
      if (bx > -24 && bx < 24 && (ly / k).abs() < 4) over(out, hex(0xFFFFFF, 0.95));
      if (bx > -28 && bx < 28 && (ly / k).abs() < 8) over(out, hex(0x9FD8FF, 0.3));
    }

    final u = lx / k, v = ly / k;
    if (u * u + v * v < 60 * 60) {
      final g = 1 - math.sqrt(u * u + v * v) / 60;
      over(out, hex(0x4FD1C5, 0.35 * g * g));
    }
    // Panels.
    for (final sgn in const [-1.0, 1.0]) {
      final v0 = sgn > 0 ? 15.0 : -37.0, v1 = sgn > 0 ? 37.0 : -15.0;
      if (u > -9 && u < 9 && v > v0 && v < v1) {
        final grid = (u.abs() < 0.9) || ((v - (v0 + v1) / 2).abs() < 0.9);
        over(out, grid ? hex(0xB8BCE0) : hex(0x8A90C8));
      }
      final s0 = sgn > 0 ? 10.0 : -15.0, s1 = sgn > 0 ? 15.0 : -10.0;
      if (u > -2 && u < 2 && v > s0 && v < s1) over(out, hex(0x9AA0C8));
    }
    // Barrel.
    if (u > 8 && u < 30 && v.abs() < 4.5) over(out, hex(0xE8ECFF));
    // Body (rounded rect).
    final bx = math.max(u.abs() - 8, 0.0), by = math.max(v.abs() - 5, 0.0);
    if (math.sqrt(bx * bx + by * by) < 6) {
      var col = hex(0x4FD1C5);
      if (u > -11 && u < 6 && v > -9 && v < -2) col = mix(col, hex(0xFFFFFF), 0.25);
      if ((u + 3) * (u + 3) + (v - 3) * (v - 3) < 12) col = hex(0x1A2040);
      over(out, col);
    }
  }
}

img.Image render(Scene scene, int size, {int ss = 4}) {
  final im = img.Image(width: size, height: size, numChannels: 4);
  for (var py = 0; py < size; py++) {
    for (var px = 0; px < size; px++) {
      var r = 0.0, g = 0.0, b = 0.0, a = 0.0;
      for (var sy = 0; sy < ss; sy++) {
        for (var sx = 0; sx < ss; sx++) {
          final c = scene.sample((px + (sx + 0.5) / ss) / size, (py + (sy + 0.5) / ss) / size);
          r += c[0] * c[3];
          g += c[1] * c[3];
          b += c[2] * c[3];
          a += c[3];
        }
      }
      final n = (ss * ss).toDouble();
      final alpha = a / n;
      im.setPixelRgba(
        px,
        py,
        alpha == 0 ? 0 : (r / a * 255).round(),
        alpha == 0 ? 0 : (g / a * 255).round(),
        alpha == 0 ? 0 : (b / a * 255).round(),
        (alpha * 255).round(),
      );
    }
  }
  return im;
}

/// The RePass Cloud mark centred on a transparent square canvas.
void splash(String markPath, String out, int canvas, int markSize) {
  final mark = img.decodePng(File(markPath).readAsBytesSync())!;
  final scaled = img.copyResize(mark, width: markSize, height: markSize, interpolation: img.Interpolation.average);
  final c = img.Image(width: canvas, height: canvas, numChannels: 4);
  img.compositeImage(c, scaled, dstX: (canvas - markSize) ~/ 2, dstY: (canvas - markSize) ~/ 2);
  File(out).writeAsBytesSync(img.encodePng(c));
  stdout.writeln(out);
}

void main() {
  Directory('assets/icon').createSync(recursive: true);
  File('assets/icon/icon.png').writeAsBytesSync(img.encodePng(render(Scene(background: true), 1024)));
  stdout.writeln('assets/icon/icon.png');
  // Adaptive icons crop to the centre 66%: shrink the artwork into it.
  File('assets/icon/icon_foreground.png').writeAsBytesSync(img.encodePng(render(Scene(background: false, scale: 0.62), 1024)));
  stdout.writeln('assets/icon/icon_foreground.png');

  const mark = 'assets/brand/repasscloud-mark.png';
  // Pre-Android 12 and iOS: the image shows at 1/4 of its pixels in dp/pt at 4x.
  splash(mark, 'assets/brand/repasscloud-mark-splash.png', 640, 520);
  // Android 12+: 1152² canvas, content must sit inside the central 768 circle.
  splash(mark, 'assets/brand/repasscloud-mark-android12.png', 1152, 520);
}
