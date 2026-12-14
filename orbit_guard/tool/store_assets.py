#!/usr/bin/env python3
"""Builds every store, social and website image for Orbit Guard.

Inputs:  store/raw/*.jpg    real screenshots captured in capture mode
                            (see store/images/README.md for how)
         assets/icon/icon.png, assets/fonts/SchibstedGrotesk-*.ttf
Output:  store/images/...   exact sizes for Google Play, the App Store,
                            X/Instagram/LinkedIn, YouTube and the website

Run from orbit_guard/:  python3 tool/store_assets.py
Needs Pillow. Every output is checked for its exact pixel size at the end.
"""
import pathlib
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
RAW = ROOT / 'store' / 'raw'
OUT = ROOT / 'store' / 'images'
FONTS = ROOT / 'assets' / 'fonts'

NAVY_TOP = (20, 24, 58)
NAVY_BOTTOM = (10, 11, 30)
INK = (24, 20, 31)
WHITE = (243, 246, 255)
DIM = (165, 176, 214)
YELLOW = (255, 210, 63)
TEAL = (78, 214, 200)
PINK = (255, 122, 182)
SPECTRUM = [(255, 190, 22), (227, 95, 154), (171, 45, 243)]


def font(weight, size):
    weight = min(weight, 800)  # the bundled family stops at ExtraBold
    return ImageFont.truetype(str(FONTS / f'SchibstedGrotesk-{weight}.ttf'), size)


def raw(name):
    path = RAW / f'{name}.jpg'
    if not path.exists():
        path = RAW / f'{name}.png'  # device captures, e.g. duo/inner-menu
    img = Image.open(path).convert('RGB')
    if name.startswith('iphone-'):
        # Simulator screenshots include the Dynamic Island cutout; paint it
        # with the background just beside it, as a device screenshot shows.
        w, h = img.size
        box = (int(w * 0.33), 0, int(w * 0.67), int(h * 0.062))
        px = img.load()
        for y in range(box[1], box[3]):
            left, right = px[box[0] - 6, y], px[box[2] + 6, y]
            for x in range(box[0], box[2]):
                t = (x - box[0]) / (box[2] - box[0])
                px[x, y] = tuple(round(left[i] + (right[i] - left[i]) * t) for i in range(3))
    return img


def gradient(size, top=NAVY_TOP, bottom=NAVY_BOTTOM):
    w, h = size
    col = Image.new('RGB', (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        col.putpixel((0, y), tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return col.resize((w, h))


def glow(canvas, center, radius, color, strength=110):
    layer = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x, y = center
    d.ellipse((x - radius, y - radius, x + radius, y + radius), fill=color + (strength,))
    layer = layer.filter(ImageFilter.GaussianBlur(radius * 0.45))
    canvas.alpha_composite(layer) if canvas.mode == 'RGBA' else canvas.paste(layer, (0, 0), layer)


def spectrum_bar(canvas, box):
    x0, y0, x1, y1 = box
    d = ImageDraw.Draw(canvas)
    w = x1 - x0
    for x in range(w):
        t = x / max(1, w - 1)
        if t < 0.5:
            a, b, u = SPECTRUM[0], SPECTRUM[1], t / 0.5
        else:
            a, b, u = SPECTRUM[1], SPECTRUM[2], (t - 0.5) / 0.5
        c = tuple(round(a[i] + (b[i] - a[i]) * u) for i in range(3))
        d.line([(x0 + x, y0), (x0 + x, y1)], fill=c)


def rounded(img, radius):
    mask = Image.new('L', img.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, img.width - 1, img.height - 1), radius, fill=255)
    out = img.convert('RGBA')
    out.putalpha(mask)
    return out


def shadow_paste(canvas, img, pos, radius, blur=40, color=(0, 0, 0, 150)):
    x, y = pos
    sh = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle((x, y + blur // 3, x + img.width, y + img.height + blur // 3), radius, fill=color)
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    canvas.alpha_composite(sh)
    canvas.alpha_composite(img, (x, y))


def text_center(d, cx, y, s, f, fill):
    w = d.textlength(s, font=f)
    d.text((cx - w / 2, y), s, font=f, fill=fill)


def fit_font(d, s, weight, size, max_w):
    while size > 10 and d.textlength(s, font=font(weight, size)) > max_w:
        size -= 2
    return font(weight, size)


def framed(shot, size, headline, sub, accent=YELLOW):
    """A store screenshot: headline and subline on top, the real screenshot
    below with rounded corners and a soft shadow."""
    w, h = size
    c = gradient(size).convert('RGBA')
    glow(c, (w // 2, int(h * 0.62)), int(w * 0.55), (59, 125, 221), 70)
    d = ImageDraw.Draw(c)
    pad = int(w * 0.07)
    hf = fit_font(d, headline, 800, int(w * 0.085), w - 2 * pad)
    top = int(h * 0.045)
    text_center(d, w // 2, top, headline, hf, WHITE)
    hb = top + hf.size * 1.12
    sf = fit_font(d, sub, 600, int(w * 0.04), w - 2 * pad)
    text_center(d, w // 2, hb + w * 0.01, sub, sf, accent)
    area_top = int(hb + w * 0.01 + sf.size * 1.6)
    area_h = h - area_top - int(h * 0.035)
    scale = min((w - 2 * pad) / shot.width, area_h / shot.height)
    sw, sh = int(shot.width * scale), int(shot.height * scale)
    img = rounded(shot.resize((sw, sh), Image.LANCZOS), int(sw * 0.06))
    shadow_paste(c, img, ((w - sw) // 2, area_top + (area_h - sh) // 2), int(sw * 0.06))
    return c.convert('RGB')


def crop_center(img, cx, cy, side_w, side_h):
    return img.crop((int(cx - side_w / 2), int(cy - side_h / 2), int(cx + side_w / 2), int(cy + side_h / 2)))


def scene_crop(shot, aspect, zoom=1.0):
    """Crop around the planet (screen centre) to the given aspect (w/h)."""
    w, h = shot.size
    ch = min(h, w / aspect) / zoom
    cw = ch * aspect
    return crop_center(shot, w / 2, h / 2, cw, ch)


def hero(size, shot, title='ORBIT GUARD', tag='One tap. Save the planet.', badge=None, text_side='left'):
    """Landscape artwork: the live game scene on one side, title on the other."""
    w, h = size
    c = gradient(size).convert('RGBA')
    scene_w = int(w * 0.56)
    scene = scene_crop(shot, scene_w / h, zoom=1.0).resize((scene_w, h), Image.LANCZOS).convert('RGBA')
    # Fade the scene's inner edge into the background.
    fade = Image.new('L', (scene_w, h), 255)
    fd = ImageDraw.Draw(fade)
    edge = int(scene_w * 0.35)
    for x in range(edge):
        a = int(255 * (x / edge) ** 1.4)
        xx = x if text_side == 'left' else scene_w - 1 - x
        fd.line([(xx, 0), (xx, h)], fill=a)
    scene.putalpha(fade)
    sx = w - scene_w if text_side == 'left' else 0
    c.alpha_composite(scene, (sx, 0))
    d = ImageDraw.Draw(c)
    tx0 = int(w * 0.06) if text_side == 'left' else int(w * 0.50)
    tw = int(w * 0.46)
    lines = title.split('\n') if '\n' in title else title.split(' ')
    tf = fit_font(d, max(lines, key=len), 900, int(h * 0.30), tw)
    total = tf.size * 0.98 * len(lines) + h * 0.12
    y = (h - total) / 2 - (h * 0.04 if badge else 0)
    for line in lines:
        d.text((tx0 + 4, y + 6), line, font=tf, fill=(10, 8, 30))
        d.text((tx0, y), line, font=tf, fill=WHITE)
        y += tf.size * 0.98
    gf = fit_font(d, tag, 700, int(h * 0.075), tw)
    d.text((tx0, y + h * 0.03), tag, font=gf, fill=YELLOW)
    if badge:
        bf = font(700, int(h * 0.05))
        by = y + h * 0.03 + gf.size * 1.6
        bw = d.textlength(badge, font=bf) + h * 0.07
        pill = Image.new('RGBA', c.size, (0, 0, 0, 0))
        ImageDraw.Draw(pill).rounded_rectangle((tx0, by, tx0 + bw, by + bf.size * 1.7), int(bf.size * 0.85),
                                               fill=(255, 255, 255, 34), outline=(255, 255, 255, 90), width=2)
        c.alpha_composite(pill)
        d = ImageDraw.Draw(c)
        d.text((tx0 + h * 0.035, by + bf.size * 0.32), badge, font=bf, fill=WHITE)
    spectrum_bar(c, (0, 0, w, max(4, h // 125)))
    return c.convert('RGB')


def thumbnail(size, shot, line1, line2, color=YELLOW):
    """YouTube thumbnail: huge readable words over the gameplay scene."""
    w, h = size
    c = gradient(size).convert('RGBA')
    scene = scene_crop(shot, 0.9, zoom=1.15).resize((int(h * 0.9), h), Image.LANCZOS).convert('RGBA')
    c.alpha_composite(scene, (w - scene.width, 0))
    shade = Image.new('RGBA', size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(shade)
    for x in range(w):
        a = int(230 * max(0, 1 - x / (w * 0.72)))
        sd.line([(x, 0), (x, h)], fill=(10, 11, 30, a))
    c.alpha_composite(shade)
    d = ImageDraw.Draw(c)
    x0 = int(w * 0.05)
    f1 = fit_font(d, line1, 900, int(h * 0.22), int(w * 0.62))
    f2 = fit_font(d, line2, 900, int(h * 0.22), int(w * 0.62))
    y = h * 0.2
    for s, f, col in ((line1, f1, WHITE), (line2, f2, color)):
        d.text((x0 + 6, y + 8), s, font=f, fill=(0, 0, 0))
        d.text((x0, y), s, font=f, fill=col)
        y += f.size * 1.05
    icon = rounded(Image.open(ROOT / 'assets' / 'icon' / 'icon.png').convert('RGB').resize((int(h * 0.16),) * 2, Image.LANCZOS), int(h * 0.035))
    c.alpha_composite(icon, (x0, int(h * 0.78)))
    d.text((x0 + icon.width + h * 0.03, h * 0.80), 'ORBIT GUARD', font=font(800, int(h * 0.075)), fill=WHITE)
    spectrum_bar(c, (0, h - max(6, h // 90), w, h))
    return c.convert('RGB')


def social_square(size, shot, headline, sub):
    w, h = size
    c = gradient(size).convert('RGBA')
    d = ImageDraw.Draw(c)
    pad = int(w * 0.07)
    hf = fit_font(d, headline, 900, int(w * 0.1), w - 2 * pad)
    text_center(d, w // 2, int(h * 0.06), headline, hf, WHITE)
    sf = fit_font(d, sub, 700, int(w * 0.045), w - 2 * pad)
    text_center(d, w // 2, int(h * 0.06 + hf.size * 1.15), sub, sf, YELLOW)
    top = int(h * 0.06 + hf.size * 1.15 + sf.size * 1.9)
    avail_h = h - top - int(h * 0.05)
    scene = scene_crop(shot, (w - 2 * pad) / avail_h, zoom=1.0).resize((w - 2 * pad, avail_h), Image.LANCZOS)
    img = rounded(scene, int(w * 0.04))
    shadow_paste(c, img, (pad, top), int(w * 0.04))
    spectrum_bar(c, (0, 0, w, max(4, h // 150)))
    return c.convert('RGB')


def save(img, rel, fmt='PNG', **kw):
    p = OUT / rel
    p.parent.mkdir(parents=True, exist_ok=True)
    if fmt == 'JPEG':
        img.convert('RGB').save(p, 'JPEG', quality=kw.get('quality', 92), optimize=True)
    elif fmt == 'WEBP':
        img.convert('RGB').save(p, 'WEBP', quality=kw.get('quality', 82), method=6)
    else:
        img.save(p, 'PNG', optimize=True)
    return p


def main():
    phone = {k: raw(f'android-phone-{k}') for k in ('menu', 'gameplay', 'boss', 'shop', 'skins')}
    iphone = {k: raw(f'iphone-{k}') for k in ('menu', 'gameplay', 'boss', 'shop', 'skins')}
    ipad = {k: raw(f'ipad-{k}') for k in ('menu', 'gameplay', 'boss', 'shop', 'skins')}
    duo_outer = {k: raw(f'duo/outer-{k}') for k in ('menu', 'gameplay', 'boss', 'shop', 'skins')}
    duo_inner = {k: raw(f'duo/inner-{k}') for k in ('menu', 'gameplay', 'boss', 'shop', 'skins')}

    captions = [
        ('gameplay', 'One tap to turn', 'Satellites fire on their own. You steer.'),
        ('boss', 'Beat the mothership', 'A boss every fifth wave', PINK),
        ('shop', 'Upgrade everything', 'Ten upgrades. Three satellites.', TEAL),
        ('skins', 'Make it yours', 'Planets, satellites and shots'),
        ('menu', 'No ads. No account.', 'Free, offline, just play.', TEAL),
    ]
    expected = {}

    def put(img, rel, size, fmt='PNG', **kw):
        assert img.size == size, (rel, img.size, size)
        expected[rel] = size
        save(img, rel, fmt, **kw)

    for i, cap in enumerate(captions, 1):
        key, head, sub = cap[0], cap[1], cap[2]
        acc = cap[3] if len(cap) > 3 else YELLOW
        put(framed(phone[key], (1080, 1920), head, sub, acc), f'google-play/phone/{i:02d}-{key}.png', (1080, 1920))
        put(framed(ipad[key], (2048, 2732), head, sub, acc), f'google-play/tablet/{i:02d}-{key}.png', (2048, 2732))
        put(framed(iphone[key], (1320, 2868), head, sub, acc), f'app-store/iphone-6.9/{i:02d}-{key}.png', (1320, 2868))
        put(framed(ipad[key], (2064, 2752), head, sub, acc), f'app-store/ipad-13/{i:02d}-{key}.png', (2064, 2752))
        # Smaller iPhone classes, so App Store Connect never has to scale.
        put(framed(iphone[key], (1206, 2622), head, sub, acc), f'app-store/iphone-6.3/{i:02d}-{key}.png', (1206, 2622))
        put(framed(iphone[key], (1284, 2778), head, sub, acc), f'app-store/iphone-6.5/{i:02d}-{key}.png', (1284, 2778))
        # iPhone Duo: real captures from the device, folded (outer) and
        # unfolded (inner), with xcrun devicectl device capture screenshot.
        put(framed(duo_outer[key], (1398, 2034), head, sub, acc), f'app-store/iphone-duo-outer/{i:02d}-{key}.png', (1398, 2034))
        put(framed(duo_inner[key], (2007, 2853), head, sub, acc), f'app-store/iphone-duo-inner/{i:02d}-{key}.png', (2007, 2853))

    icon = Image.open(ROOT / 'assets' / 'icon' / 'icon.png').convert('RGB')
    put(icon.resize((512, 512), Image.LANCZOS), 'google-play/icon-512.png', (512, 512))
    put(icon.resize((1024, 1024), Image.LANCZOS), 'app-store/icon-1024.png', (1024, 1024))
    # App Store creative assets (iOS 27+): product page header, search
    # results and the universal asset that can stand in for both. Rendered
    # from the game by tool/render_key_art.dart (one moment of wave 10, the
    # planet and orbit inside each of Apple's art safe areas), no text.
    for name, size in (('header', (3840, 1646)), ('search', (3840, 2560)), ('universal', (5244, 2950))):
        art = Image.open(RAW / 'key-art' / f'{name}.png').convert('RGB')
        rel = {'header': 'product-page-header', 'search': 'search-results', 'universal': 'universal'}[name]
        put(art, f'app-store/creative/{rel}-{size[0]}x{size[1]}.png', size)
    put(Image.open(RAW / 'key-art' / 'search.png').convert('RGB').resize((1920, 1280), Image.LANCZOS),
        'app-store/creative/search-results-1920x1280.png', (1920, 1280))
    put(hero((1024, 500), phone['gameplay'], badge='Free · No ads'), 'google-play/feature-graphic-1024x500.png', (1024, 500))

    # Social.
    put(hero((1600, 900), phone['boss'], badge='Free on Android and iOS'), 'social/x-post-1600x900.png', (1600, 900))
    put(hero((1200, 675), phone['gameplay'], badge='Free on Android and iOS'), 'social/x-post-1200x675.png', (1200, 675))
    put(hero((1500, 500), phone['gameplay'], tag='One tap. Save the planet.', text_side='right'), 'social/x-header-1500x500.png', (1500, 500))
    put(social_square((1080, 1080), phone['gameplay'], 'ORBIT GUARD', 'One tap. Save the planet.'), 'social/square-1080.png', (1080, 1080))
    put(social_square((1080, 1350), phone['boss'], 'Beat the mothership', 'Orbit Guard · free on Android and iOS'), 'social/portrait-1080x1350.png', (1080, 1350))
    put(hero((1200, 627), phone['gameplay'], badge='Free on Android and iOS'), 'social/linkedin-1200x627.png', (1200, 627))
    put(framed(phone['gameplay'], (1080, 1920), 'One tap. Save the planet.', 'Orbit Guard · free on Android and iOS'), 'social/story-1080x1920.png', (1080, 1920))

    # YouTube thumbnails.
    put(thumbnail((1280, 720), phone['boss'], 'ONE TAP.', 'SAVE THE PLANET.'), 'youtube/thumb-main.jpg', (1280, 720), 'JPEG')
    put(thumbnail((1280, 720), phone['gameplay'], 'JUST ONE', 'TAP?', TEAL), 'youtube/thumb-short-one-tap.jpg', (1280, 720), 'JPEG')
    put(thumbnail((1280, 720), phone['boss'], 'BEAT THE', 'MOTHERSHIP', PINK), 'youtube/thumb-short-boss.jpg', (1280, 720), 'JPEG')

    # Website (repasscloud.com/products/orbit-guard/).
    for k in ('menu', 'gameplay', 'boss', 'shop'):
        put(phone[k].resize((540, 960), Image.LANCZOS), f'web/{k}.webp', (540, 960), 'WEBP')
    put(hero((1200, 630), phone['gameplay'], badge='Free on Android and iOS'), 'web/og-orbit-guard.png', (1200, 630))
    put(icon.resize((256, 256), Image.LANCZOS), 'web/orbit-guard-icon.png', (256, 256))

    # Verify sizes, colour mode and store file-size limits.
    bad = 0
    for rel, size in expected.items():
        p = OUT / rel
        with Image.open(p) as im:
            ok = im.size == size and im.mode == 'RGB'
        mb = p.stat().st_size / 1e6
        limit = 1.0 if rel.startswith('google-play/icon') or 'feature' in rel else 8.0
        if mb > limit:
            ok = False
        bad += not ok
        print(f"{'ok ' if ok else 'BAD'} {rel:52} {size[0]}x{size[1]}  {mb:.2f} MB")
    print(f'{len(expected)} images, {bad} problems')
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
