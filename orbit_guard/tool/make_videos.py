#!/usr/bin/env python3
"""Builds the Orbit Guard trailer and two YouTube Shorts.

Inputs:
  store/video/footage/early.mp4   1080x1920 screen recording, waves 1-4 (capture mode)
  store/video/footage/late.mp4    1080x1920 recording: shop, skins, waves 9-11 with boss
  store/video/footage/ipad.mp4    iPad simulator recording (tablet segment)
  store/video/vo/<id>.wav         optional human voice-over; otherwise macOS `say`
  assets/audio/music.wav          the game's own music, ducked under the voice

Outputs (store/video/):
  orbit-guard-trailer.mp4   1920x1080, gameplay left, text + voice-over right
  short-one-tap.mp4         1080x1920
  short-boss.mp4            1080x1920
  *.srt                     captions for upload

Run from orbit_guard/:  python3 tool/make_videos.py
Needs ffmpeg (with libx264) and Pillow; voice-over uses macOS `say`.
"""
import json
import pathlib
import shutil
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
VID = ROOT / 'store' / 'video'
FOOT = VID / 'footage'
VO_DIR = VID / 'vo'
WORK = ROOT / 'build' / 'video'
FONTS = ROOT / 'assets' / 'fonts'
VOICE = 'Lee (Premium)'
FPS = 30

NAVY_TOP = (20, 24, 58)
NAVY_BOTTOM = (10, 11, 30)
WHITE = (243, 246, 255)
DIM = (165, 176, 214)
YELLOW = (255, 210, 63)
TEAL = (78, 214, 200)
PINK = (255, 122, 182)

# Footage windows are (file, start seconds). Segment length follows the
# voice-over, so only the start is chosen by hand.
TRAILER = [
    dict(id='main-1', clip=('early', 0.5), heading='Orbit Guard', lines=['One tap. Save the planet.'], color=YELLOW,
         vo="This is Orbit Guard. A one-tap arcade game where you protect a planet from everything space throws at it."),
    dict(id='main-2', clip=('early', 12.0), heading='One tap to turn', lines=['Satellites fire on their own', 'Tap anywhere to reverse'], color=TEAL,
         vo="Your satellite orbits the planet and fires on its own. Tap anywhere, and it reverses direction. That's the whole control."),
    dict(id='main-3', clip=('late', 40.0), heading='Five enemies', lines=['Rocks', 'Rocks that split', 'Spiralling saucers', 'Comets', 'Shield drones'], color=YELLOW,
         vo="Rocks come straight in. Big rocks split. Saucers spiral, comets flash a warning before they strike, and shield drones can only be hit from behind."),
    dict(id='main-4', clip=('late', 79.0), heading='The mothership', lines=['Every fifth wave', 'Drops saucers', 'Huge payout'], color=PINK,
         vo="Every fifth wave, the mothership arrives. It circles the planet and drops saucers. Take it down for a huge payout."),
    dict(id='main-5', clip=('late', 5.0), heading='Upgrade everything', lines=['Ten upgrades', 'Up to three satellites', 'Auto shockwave', 'Hold to boost'], color=TEAL,
         vo="Spend your coins on ten upgrades. Fire rate, damage, pierce, extra satellites, an automatic shockwave and more."),
    dict(id='main-6', clip=('late', 131.0), heading='Perfect waves', lines=['No hits taken?', 'Your multiplier climbs'], color=YELLOW,
         vo="Clear a wave without taking a hit, and your coin multiplier climbs."),
    dict(id='main-7', clip=('late', 21.0), heading='Make it yours', lines=['Planets', 'Satellites', 'Shots'], color=PINK,
         vo="Unlock new planets, satellite colours and shots."),
    dict(id='main-8', clip=('ipad', 2.0), heading='Plays everywhere', lines=['Phones, tablets and foldables', 'No ads · No account', 'Plays offline'], color=TEAL,
         vo="It plays on phones, tablets and foldables. No ads, no account, and it works offline."),
    dict(id='main-9', clip=None, heading='Free on Android and iOS', lines=['repasscloud.com/products/orbit-guard'], color=YELLOW,
         vo="Orbit Guard. One tap. Save the planet. Free on Android and iOS."),
]

SHORT_TAP = [
    dict(id='tap-1', clip=('early', 9.0), caption='ONE TAP.', vo="One tap. That's all you get."),
    dict(id='tap-2', clip=('early', 13.0), caption='TAP = REVERSE', vo="Your satellites fire on their own. Tap to reverse your orbit."),
    dict(id='tap-3', clip=('late', 43.5), caption="DON'T LET THEM LAND", vo="Swing round to meet every rock, saucer and comet before it hits."),
    dict(id='tap-4', clip=('late', 140.0), caption='HOW FAR CAN YOU GO?', vo="How many waves can you survive?"),
    dict(id='tap-5', clip=None, caption='', vo="Orbit Guard. Free on Android and iOS."),
]

SHORT_BOSS = [
    dict(id='boss-1', clip=('late', 77.5), caption='WAVE 10', vo="Wave ten. Here it comes."),
    dict(id='boss-2', clip=('late', 82.0), caption='THE MOTHERSHIP', vo="The mothership circles your planet and drops saucers."),
    dict(id='boss-3', clip=('late', 95.0), caption='3 SATELLITES + SHOCKWAVE', vo="Three satellites and an automatic shockwave. Upgrades matter."),
    dict(id='boss-4', clip=('late', 127.5), caption='BOSS DOWN', vo="Bring it down, and bank the coins."),
    dict(id='boss-5', clip=None, caption='', vo="Orbit Guard. Free on Android and iOS."),
]

# Optional overrides measured from the actual footage (written by hand after
# reviewing the recordings): {"main-3": 40.5, ...}
OFFSETS_FILE = VID / 'clip-offsets.json'


def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        sys.stderr.write(r.stderr[-3000:])
        raise SystemExit(f'failed: {" ".join(map(str, cmd[:6]))} ...')
    return r.stdout


def duration(path):
    return float(run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', str(path)]).strip())


def font(weight, size):
    return ImageFont.truetype(str(FONTS / f'SchibstedGrotesk-{min(weight, 800)}.ttf'), size)


def gradient(size):
    w, h = size
    col = Image.new('RGB', (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        col.putpixel((0, y), tuple(round(NAVY_TOP[i] + (NAVY_BOTTOM[i] - NAVY_TOP[i]) * t) for i in range(3)))
    return col.resize((w, h)).convert('RGBA')


def spectrum(img, box):
    stops = [(255, 190, 22), (227, 95, 154), (171, 45, 243)]
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = box
    for x in range(x0, x1):
        t = (x - x0) / max(1, x1 - x0 - 1)
        a, b, u = (stops[0], stops[1], t / 0.5) if t < 0.5 else (stops[1], stops[2], (t - 0.5) / 0.5)
        d.line([(x, y0), (x, y1)], fill=tuple(round(a[i] + (b[i] - a[i]) * u) for i in range(3)) + (255,))


def voice(seg):
    """The segment's voice-over as a 48 kHz stereo WAV; returns (path, seconds)."""
    out = WORK / f"{seg['id']}.wav"
    human = VO_DIR / f"{seg['id']}.wav"
    if human.exists():
        run(['ffmpeg', '-y', '-v', 'error', '-i', str(human), '-ar', '48000', '-ac', '2', str(out)])
    else:
        aiff = WORK / f"{seg['id']}.aiff"
        run(['say', '-v', VOICE, '-r', '178', '-o', str(aiff), seg['vo']])
        run(['ffmpeg', '-y', '-v', 'error', '-i', str(aiff), '-ar', '48000', '-ac', '2', str(out)])
    return out, duration(out)


# ----------------------------------------------------------------- trailer

PHONE_BOX = (170, 40, 562, 1000)    # x, y, w, h of the 9:16 footage
TABLET_BOX = (70, 115, 750, 1000)   # 3:4 iPad footage (taller than wide)
TEXT_X = 900


def trailer_panel(seg, path):
    w, h = 1920, 1080
    img = gradient((w, h))
    glow = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((1100, 150, 1900, 950), fill=(59, 125, 221, 50))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(160)))
    d = ImageDraw.Draw(img)
    end = seg['clip'] is None
    if not end:
        x, y, bw, bh = TABLET_BOX if seg['clip'][0] == 'ipad' else PHONE_BOX
        if seg['clip'][0] == 'ipad':
            bh = int(bw * 2752 / 2064)
            y = (h - bh) // 2
        # Soft shadow, then a transparent rounded window for the footage.
        sh = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        ImageDraw.Draw(sh).rounded_rectangle((x, y + 14, x + bw, y + bh + 14), 36, fill=(0, 0, 0, 170))
        img.alpha_composite(sh.filter(ImageFilter.GaussianBlur(26)))
        hole = Image.new('L', (w, h), 255)
        ImageDraw.Draw(hole).rounded_rectangle((x, y, x + bw, y + bh), 36, fill=0)
        img.putalpha(hole)
        d = ImageDraw.Draw(img)
        # Brand row.
        mark = Image.open(ROOT / 'assets' / 'brand' / 'repasscloud-mark.png').convert('RGBA').resize((54, 54), Image.LANCZOS)
        img.alpha_composite(mark, (TEXT_X, 92))
        d.text((TEXT_X + 72, 100), 'ORBIT GUARD', font=font(800, 34), fill=WHITE)
        d.text((TEXT_X + 72 + d.textlength('ORBIT GUARD  ', font=font(800, 34)), 104), 'by RePass Cloud', font=font(600, 26), fill=DIM)
        hf = font(800, 92)
        while d.textlength(seg['heading'], font=hf) > 1840 - TEXT_X and hf.size > 40:
            hf = font(800, hf.size - 4)
        y0 = 300
        d.text((TEXT_X, y0), seg['heading'], font=hf, fill=WHITE)
        d.rectangle((TEXT_X, y0 + hf.size + 30, TEXT_X + 120, y0 + hf.size + 38), fill=seg['color'] + (255,))
        ly = y0 + hf.size + 80
        lf = font(700, 46 if len(seg['lines']) <= 3 else 40)
        for line in seg['lines']:
            d.ellipse((TEXT_X, ly + lf.size * 0.42, TEXT_X + 14, ly + lf.size * 0.42 + 14), fill=seg['color'] + (255,))
            d.text((TEXT_X + 36, ly), line, font=lf, fill=WHITE)
            ly += lf.size * 1.55
    else:
        icon = Image.open(ROOT / 'assets' / 'icon' / 'icon.png').convert('RGBA').resize((260, 260), Image.LANCZOS)
        m = Image.new('L', icon.size, 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, 259, 259), 58, fill=255)
        icon.putalpha(m)
        img.alpha_composite(icon, ((w - 260) // 2, 170))
        def center(s, f, y, fill):
            d.text(((w - d.textlength(s, font=f)) / 2, y), s, font=f, fill=fill)
        center('ORBIT GUARD', font(800, 120), 470, WHITE)
        center('One tap. Save the planet.', font(700, 52), 620, YELLOW)
        center('Free on Google Play and the App Store · No ads', font(600, 38), 730, WHITE)
        center('repasscloud.com/products/orbit-guard', font(600, 32), 800, DIM)
        mark = Image.open(ROOT / 'assets' / 'brand' / 'repasscloud-logo-white.png').convert('RGBA')
        mark = mark.resize((300, int(300 * mark.height / mark.width)), Image.LANCZOS)
        img.alpha_composite(mark, ((w - 300) // 2, 930))
    spectrum(img, (0, 0, w, 8))
    img.save(path)


def footage(name):
    return FOOT / {'early': 'early.mp4', 'late': 'late.mp4', 'ipad': 'ipad.mp4'}[name]


def build_trailer(offsets):
    segs, t = [], 0.0
    for i, seg in enumerate(TRAILER):
        wav, d = voice(seg)
        lead = 0.6 if i == 0 else 0.25
        tail = 1.6 if seg['clip'] is None else 0.55
        segs.append(dict(seg, wav=wav, vo_dur=d, start=t, lead=lead, dur=lead + d + tail))
        t += lead + d + tail
    parts = []
    for i, s in enumerate(segs):
        panel = WORK / f"{s['id']}.png"
        trailer_panel(s, panel)
        out = WORK / f"{s['id']}.mp4"
        if s['clip'] is None:
            run(['ffmpeg', '-y', '-v', 'error', '-loop', '1', '-t', f"{s['dur']:.3f}", '-i', str(panel),
                 '-vf', f'fps={FPS},format=yuv420p,fade=in:st=0:d=0.4', '-c:v', 'libx264', '-preset', 'medium', '-crf', '18', str(out)])
        else:
            name, start = s['clip']
            start = offsets.get(s['id'], start)
            if name == 'ipad':
                x, _, bw, _ = TABLET_BOX
                bh = int(bw * 2752 / 2064)
                y = (1080 - bh) // 2
            else:
                x, y, bw, bh = PHONE_BOX
            vf = (f'[1:v]fps={FPS},scale={bw}:{bh}:flags=lanczos,setsar=1[f];'
                  f'color=c=0x0a0b1e:s=1920x1080:r={FPS}[bg];[bg][f]overlay={x}:{y}[v1];'
                  f'[0:v]format=rgba[p];[v1][p]overlay=0:0,format=yuv420p,'
                  f'fade=in:st=0:d=0.25,fade=out:st={s["dur"] - 0.25:.3f}:d=0.25[v]')
            run(['ffmpeg', '-y', '-v', 'error', '-loop', '1', '-t', f"{s['dur']:.3f}", '-i', str(panel),
                 '-ss', f'{start:.3f}', '-t', f"{s['dur']:.3f}", '-i', str(footage(name)),
                 '-filter_complex', vf, '-map', '[v]', '-t', f"{s['dur']:.3f}",
                 '-c:v', 'libx264', '-preset', 'medium', '-crf', '18', str(out)])
        parts.append(out)
    return finish('orbit-guard-trailer', parts, segs)


# ----------------------------------------------------------------- shorts

def caption_png(text, path, color=YELLOW):
    w, h = 1080, 1920
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    if text:
        d = ImageDraw.Draw(img)
        f = font(800, 104)
        while d.textlength(text, font=f) > w - 110 and f.size > 40:
            f = font(800, f.size - 4)
        tw = d.textlength(text, font=f)
        y = 1330
        pad = 34
        box = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        ImageDraw.Draw(box).rounded_rectangle(((w - tw) / 2 - pad, y - 18, (w + tw) / 2 + pad, y + f.size + 34), 30, fill=(8, 9, 26, 205))
        img.alpha_composite(box)
        d = ImageDraw.Draw(img)
        d.text(((w - tw) / 2, y), text, font=f, fill=color, stroke_width=3, stroke_fill=(8, 9, 26))
    img.save(path)


def end_card_vertical(path):
    w, h = 1080, 1920
    img = gradient((w, h))
    d = ImageDraw.Draw(img)
    icon = Image.open(ROOT / 'assets' / 'icon' / 'icon.png').convert('RGBA').resize((340, 340), Image.LANCZOS)
    m = Image.new('L', icon.size, 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, 339, 339), 76, fill=255)
    icon.putalpha(m)
    img.alpha_composite(icon, ((w - 340) // 2, 470))

    def center(s, f, y, fill):
        d.text(((w - d.textlength(s, font=f)) / 2, y), s, font=f, fill=fill)
    center('ORBIT GUARD', font(800, 118), 880, WHITE)
    center('One tap. Save the planet.', font(700, 56), 1030, YELLOW)
    center('Free on Android & iOS', font(700, 52), 1180, WHITE)
    center('No ads · No account', font(600, 44), 1260, TEAL)
    logo = Image.open(ROOT / 'assets' / 'brand' / 'repasscloud-logo-white.png').convert('RGBA')
    logo = logo.resize((360, int(360 * logo.height / logo.width)), Image.LANCZOS)
    img.alpha_composite(logo, ((w - 360) // 2, 1560))
    spectrum(img, (0, 0, w, 10))
    img.save(path)


def build_short(name, script, offsets):
    segs, t = [], 0.0
    for i, seg in enumerate(script):
        wav, d = voice(seg)
        lead = 0.35 if i == 0 else 0.15
        tail = 1.4 if seg['clip'] is None else 0.35
        segs.append(dict(seg, wav=wav, vo_dur=d, start=t, lead=lead, dur=lead + d + tail))
        t += lead + d + tail
    end_png = WORK / 'end-vertical.png'
    end_card_vertical(end_png)
    parts = []
    for s in segs:
        out = WORK / f"{s['id']}.mp4"
        if s['clip'] is None:
            run(['ffmpeg', '-y', '-v', 'error', '-loop', '1', '-t', f"{s['dur']:.3f}", '-i', str(end_png),
                 '-vf', f'fps={FPS},format=yuv420p,fade=in:st=0:d=0.3', '-c:v', 'libx264', '-preset', 'medium', '-crf', '18', str(out)])
        else:
            cap = WORK / f"{s['id']}-cap.png"
            caption_png(s['caption'], cap, PINK if name == 'short-boss' and 'MOTHER' in s['caption'] else YELLOW)
            src, start = s['clip']
            start = offsets.get(s['id'], start)
            vf = (f'[0:v]fps={FPS},scale=1080:1920:flags=lanczos,setsar=1[f];[1:v]format=rgba[c];'
                  f'[f][c]overlay=0:0,format=yuv420p[v]')
            run(['ffmpeg', '-y', '-v', 'error', '-ss', f'{start:.3f}', '-t', f"{s['dur']:.3f}", '-i', str(footage(src)),
                 '-loop', '1', '-t', f"{s['dur']:.3f}", '-i', str(cap), '-filter_complex', vf, '-map', '[v]',
                 '-t', f"{s['dur']:.3f}", '-c:v', 'libx264', '-preset', 'medium', '-crf', '18', str(out)])
        parts.append(out)
    return finish(name, parts, segs)


# ----------------------------------------------------------------- shared

def srt_time(t):
    ms = int(round(t * 1000))
    return f'{ms // 3600000:02d}:{ms // 60000 % 60:02d}:{ms // 1000 % 60:02d},{ms % 1000:03d}'


def finish(name, parts, segs):
    total = sum(s['dur'] for s in segs)
    lst = WORK / f'{name}-parts.txt'
    lst.write_text(''.join(f"file '{p}'\n" for p in parts))
    silent = WORK / f'{name}-video.mp4'
    run(['ffmpeg', '-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', str(lst), '-c', 'copy', str(silent)])
    # Voice-over: each line placed at its segment start.
    inputs, filters = [], []
    for i, s in enumerate(segs):
        inputs += ['-i', str(s['wav'])]
        ms = int((s['start'] + s['lead']) * 1000)
        filters.append(f'[{i}:a]adelay={ms}|{ms}[a{i}]')
    vo = WORK / f'{name}-vo.wav'
    mix = ''.join(f'[a{i}]' for i in range(len(segs)))
    run(['ffmpeg', '-y', '-v', 'error', *inputs, '-filter_complex',
         ';'.join(filters) + f';{mix}amix=inputs={len(segs)}:normalize=0,apad,atrim=0:{total:.3f}[vo]',
         '-map', '[vo]', '-ar', '48000', str(vo)])
    # Music under the voice, ducked whenever the narrator speaks; fade out at the end.
    music = ROOT / 'assets' / 'audio' / 'music.wav'
    final = VID / f'{name}.mp4'
    fc = (f'[1:a]volume=0.55,aloop=loop=-1:size=2e9,atrim=0:{total:.3f},'
          f'afade=t=in:d=0.8,afade=t=out:st={total - 2.0:.3f}:d=2.0,aformat=channel_layouts=stereo,aresample=48000[m];'
          f'[2:a]asplit[v1][v2];[m][v1]sidechaincompress=threshold=0.03:ratio=8:attack=20:release=400[duck];'
          f'[duck][v2]amix=inputs=2:normalize=0,loudnorm=I=-14:TP=-1.5:LRA=11[a]')
    run(['ffmpeg', '-y', '-v', 'error', '-i', str(silent), '-i', str(music), '-i', str(vo),
         '-filter_complex', fc, '-map', '0:v', '-map', '[a]', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k',
         '-ar', '48000', '-movflags', '+faststart', '-shortest', str(final)])
    # Captions.
    lines = []
    for i, s in enumerate(segs, 1):
        a = s['start'] + s['lead']
        lines.append(f"{i}\n{srt_time(a)} --> {srt_time(a + s['vo_dur'])}\n{s['vo']}\n")
    (VID / f'{name}.srt').write_text('\n'.join(lines))
    print(f'{final.relative_to(ROOT)}  {duration(final):.1f}s')
    return final


def main():
    if not shutil.which('ffmpeg'):
        raise SystemExit('ffmpeg not found')
    WORK.mkdir(parents=True, exist_ok=True)
    offsets = json.loads(OFFSETS_FILE.read_text()) if OFFSETS_FILE.exists() else {}
    which = sys.argv[1:] or ['trailer', 'short-one-tap', 'short-boss']
    if 'trailer' in which:
        build_trailer(offsets)
    if 'short-one-tap' in which:
        build_short('short-one-tap', SHORT_TAP, offsets)
    if 'short-boss' in which:
        build_short('short-boss', SHORT_BOSS, offsets)


if __name__ == '__main__':
    main()
