"""Generate mockup SVGs for the game-ideas pack. Usage: python3 make_svgs.py <out_dir>"""
import math, os, sys

OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)

W, H = 390, 844
P = dict(bg="#151a33", bg2="#20264a", player="#4fd1c5", enemy="#f25f5c", flyer="#ff9f43",
         coin="#ffd23f", bullet="#ffffff", text="#e8ecff", dim="#8a93c2", good="#7bd389")
FONT = "font-family='Helvetica, Arial, sans-serif'"


def frame(title, body, hint, extra_hud=""):
    return f"""<svg xmlns='http://www.w3.org/2000/svg' width='{W+40}' height='{H+90}' viewBox='0 0 {W+40} {H+90}'>
<rect width='100%' height='100%' fill='#0b0e1f'/>
<text x='{(W+40)/2}' y='34' {FONT} font-size='22' font-weight='700' fill='{P['text']}' text-anchor='middle'>{title}</text>
<g transform='translate(20,55)'>
<clipPath id='scr'><rect width='{W}' height='{H}' rx='34'/></clipPath>
<g clip-path='url(#scr)'>
<rect width='{W}' height='{H}' fill='{P['bg']}'/>
{body}
<!-- HUD -->
<rect width='{W}' height='86' fill='#000' opacity='0.35'/>
<circle cx='34' cy='58' r='10' fill='{P['coin']}'/><text x='52' y='64' {FONT} font-size='18' font-weight='700' fill='{P['text']}'>1,284</text>
<rect x='140' y='44' width='70' height='28' rx='14' fill='{P['coin']}'/><text x='175' y='64' {FONT} font-size='16' font-weight='800' fill='#151a33' text-anchor='middle'>x3.5</text>
<text x='{W-24}' y='64' {FONT} font-size='18' font-weight='700' fill='{P['text']}' text-anchor='end'>{extra_hud}</text>
<!-- control hint -->
<rect x='20' y='{H-74}' width='{W-40}' height='44' rx='22' fill='#000' opacity='0.45'/>
<text x='{W/2}' y='{H-46}' {FONT} font-size='15' fill='{P['text']}' text-anchor='middle'>{hint}</text>
</g>
<rect width='{W}' height='{H}' rx='34' fill='none' stroke='#3a4278' stroke-width='6'/>
</g>
</svg>"""


def stick(x, y, color, s=1.0, gun=None):
    """Simple stick figure with round head. gun: 'left'/'right'/'down'/None."""
    g = f"<g transform='translate({x},{y}) scale({s})' stroke='{color}' stroke-width='5' stroke-linecap='round' fill='none'>"
    g += f"<circle cx='0' cy='-38' r='11' fill='{color}' stroke='none'/>"
    g += "<line x1='0' y1='-26' x2='0' y2='0'/><line x1='0' y1='0' x2='-10' y2='22'/><line x1='0' y1='0' x2='10' y2='22'/>"
    if gun == 'right':
        g += f"<line x1='0' y1='-18' x2='16' y2='-18'/><rect x='12' y='-23' width='22' height='9' fill='{P['dim']}' stroke='none'/>"
    elif gun == 'left':
        g += f"<line x1='0' y1='-18' x2='-16' y2='-18'/><rect x='-34' y='-23' width='22' height='9' fill='{P['dim']}' stroke='none'/>"
    elif gun == 'down':
        g += f"<line x1='0' y1='-18' x2='0' y2='-4'/><rect x='-5' y='-6' width='10' height='22' fill='{P['dim']}' stroke='none'/>"
    else:
        g += "<line x1='0' y1='-18' x2='-12' y2='-8'/><line x1='0' y1='-18' x2='12' y2='-8'/>"
    return g + "</g>"


def blob(x, y, r, color, eyes=True):
    s = f"<circle cx='{x}' cy='{y}' r='{r}' fill='{color}'/>"
    if eyes:
        s += f"<circle cx='{x-r*0.35}' cy='{y-r*0.2}' r='{r*0.18}' fill='#fff'/><circle cx='{x+r*0.35}' cy='{y-r*0.2}' r='{r*0.18}' fill='#fff'/>"
    return s


def bat(x, y, s=1.0, color=None):
    c = color or P['flyer']
    return (f"<g transform='translate({x},{y}) scale({s})'><path d='M-26,0 Q-14,-16 -6,-2 Q0,-10 6,-2 Q14,-16 26,0 Q12,-4 0,8 Q-12,-4 -26,0Z' fill='{c}'/>"
            f"<circle cx='-3' cy='-1' r='2' fill='#fff'/><circle cx='3' cy='-1' r='2' fill='#fff'/></g>")


def coin(x, y, r=7):
    return f"<circle cx='{x}' cy='{y}' r='{r}' fill='{P['coin']}' stroke='#b8901a' stroke-width='2'/>"


def bullet(x1, y1, x2, y2):
    return f"<line x1='{x1}' y1='{y1}' x2='{x2}' y2='{y2}' stroke='{P['bullet']}' stroke-width='4' stroke-linecap='round'/>"


def label(x, y, txt, color=None, size=13, anchor='middle'):
    return f"<text x='{x}' y='{y}' {FONT} font-size='{size}' fill='{color or P['dim']}' text-anchor='{anchor}'>{txt}</text>"


files = {}

# 01 Last Lantern -------------------------------------------------------------
cx, cy = W/2, 470
b = f"<rect width='{W}' height='{H}' fill='#0a0c1a'/>"
# beam (cone pointing upper-right)
ang = math.radians(-50); spread = math.radians(18); L = 420
p1 = (cx + L*math.cos(ang-spread), cy + L*math.sin(ang-spread))
p2 = (cx + L*math.cos(ang+spread), cy + L*math.sin(ang+spread))
b += "<defs><radialGradient id='glow'><stop offset='0' stop-color='#fff6c2' stop-opacity='0.55'/><stop offset='1' stop-color='#fff6c2' stop-opacity='0'/></radialGradient>"
b += "<linearGradient id='beam' x1='0' y1='1' x2='1' y2='0'><stop offset='0' stop-color='#fff2a8' stop-opacity='0.9'/><stop offset='1' stop-color='#fff2a8' stop-opacity='0.05'/></linearGradient></defs>"
b += f"<polygon points='{cx},{cy} {p1[0]:.0f},{p1[1]:.0f} {p2[0]:.0f},{p2[1]:.0f}' fill='url(#beam)'/>"
b += f"<circle cx='{cx}' cy='{cy}' r='110' fill='url(#glow)'/>"
# lighthouse
b += f"<polygon points='{cx-22},{cy+60} {cx+22},{cy+60} {cx+14},{cy-10} {cx-14},{cy-10}' fill='#e8ecff'/>"
b += f"<rect x='{cx-22}' y='{cy+20}' width='44' height='12' fill='{P['enemy']}'/><rect x='{cx-18}' y='{cy-6}' width='36' height='10' fill='{P['enemy']}'/>"
b += f"<rect x='{cx-12}' y='{cy-30}' width='24' height='22' rx='4' fill='{P['coin']}'/><polygon points='{cx-16},{cy-30} {cx+16},{cy-30} {cx},{cy-46}' fill='#e8ecff'/>"
# shadows around
import random
random.seed(3)
for i in range(16):
    a = random.uniform(0, 2*math.pi); d = random.uniform(160, 330)
    x, y = cx + d*math.cos(a), cy + d*math.sin(a)
    if 120 < y < H-90:
        inbeam = abs((math.atan2(y-cy, x-cx) - ang + math.pi) % (2*math.pi) - math.pi) < spread
        col = '#ff7a59' if inbeam else '#3b2d5c'
        b += f"<path d='M{x-16},{y+14} Q{x-18},{y-18} {x},{y-20} Q{x+18},{y-18} {x+16},{y+14} L{x+8},{y+6} L{x},{y+14} L{x-8},{y+6}Z' fill='{col}'/>"
        b += f"<circle cx='{x-6}' cy='{y-6}' r='3' fill='#ffec99'/><circle cx='{x+6}' cy='{y-6}' r='3' fill='#ffec99'/>"
        if inbeam:
            b += label(x, y-28, 'burning!', '#ffb199', 11)
# oil gauge
b += f"<rect x='24' y='104' width='{W-48}' height='14' rx='7' fill='#2a2f55'/><rect x='24' y='104' width='{(W-48)*0.62:.0f}' height='14' rx='7' fill='{P['coin']}'/>"
b += label(30, 136, 'OIL 62%  (kills refill it)', P['text'], 12, 'start')
b += coin(cx+120, cy-60) + coin(cx+136, cy-48)
files['01-last-lantern'] = frame('01 · Last Lantern', b, 'Drag anywhere to sweep the beam', 'Night 4')

# 02 Downshaft ---------------------------------------------------------------
b = ""
b += f"<rect x='0' y='0' width='50' height='{H}' fill='#2a2f55'/><rect x='{W-50}' y='0' width='50' height='{H}' fill='#2a2f55'/>"
for y in range(0, H, 60):
    b += f"<rect x='6' y='{y+8}' width='36' height='22' rx='4' fill='#353b6b'/><rect x='{W-42}' y='{y+38}' width='36' height='22' rx='4' fill='#353b6b'/>"
# speed lines
for x in (90, 150, 250, 320):
    b += f"<line x1='{x}' y1='120' x2='{x}' y2='200' stroke='#2f3666' stroke-width='3'/>"
px, py = 190, 260
b += stick(px, py, P['player'], 1.1, gun='down')
for i, yy in enumerate((310, 350, 395, 445)):
    b += bullet(px, yy, px, yy+18)
b += f"<path d='M{px-26},{py-60} q-8,-24 0,-40 M{px+26},{py-60} q8,-24 0,-40' stroke='{P['dim']}' stroke-width='3' fill='none'/>"
b += blob(190, 520, 26, P['enemy']) + label(190, 560, 'rising blob', P['dim'], 11)
b += blob(110, 640, 20, P['enemy']) + blob(290, 600, 22, P['enemy'])
b += bat(280, 430, 1.1) + bat(100, 480, 0.9)
b += f"<rect x='60' y='700' width='120' height='16' rx='4' fill='#7a5c3a'/>" + label(120, 735, 'ledge (lands = combo)', P['dim'], 11)
b += coin(150, 210) + coin(240, 180) + coin(200, 150)
b += label(W/2, 120, 'DEPTH 482 m', P['text'], 15)
files['02-downshaft'] = frame('02 · Downshaft', b, '← swipe / tilt to steer →  (gun auto-fires down)', 'HP ♥♥♥')

# 03 Orbit Guard -------------------------------------------------------------
cx, cy = W/2, 470
b = ""
random.seed(7)
for i in range(60):
    b += f"<circle cx='{random.uniform(0,W):.0f}' cy='{random.uniform(90,H):.0f}' r='{random.choice([1,1,1.5,2])}' fill='#fff' opacity='{random.uniform(0.3,0.9):.2f}'/>"
b += f"<circle cx='{cx}' cy='{cy}' r='95' fill='none' stroke='{P['dim']}' stroke-width='2' stroke-dasharray='6 8'/>"
b += f"<circle cx='{cx}' cy='{cy}' r='52' fill='#3c78d8'/><path d='M{cx-40},{cy-20} q20,-10 30,6 q10,14 30,4 M{cx-30},{cy+26} q16,-12 40,2' stroke='{P['good']}' stroke-width='9' fill='none' stroke-linecap='round'/>"
# planet HP ring
b += f"<circle cx='{cx}' cy='{cy}' r='60' fill='none' stroke='{P['good']}' stroke-width='5' stroke-dasharray='280 400' transform='rotate(-90 {cx} {cy})'/>"
sa = math.radians(-35); sx, sy = cx + 95*math.cos(sa), cy + 95*math.sin(sa)
b += f"<g transform='translate({sx:.0f},{sy:.0f}) rotate({math.degrees(sa):.0f})'><rect x='-12' y='-10' width='24' height='20' rx='4' fill='{P['player']}'/><rect x='-30' y='-4' width='14' height='8' fill='{P['dim']}'/><rect x='16' y='-4' width='14' height='8' fill='{P['dim']}'/><rect x='10' y='-3' width='20' height='6' fill='#fff'/></g>"
for k in (1, 2, 3):
    d = 95 + k*38
    b += bullet(cx + d*math.cos(sa), cy + d*math.sin(sa), cx + (d+16)*math.cos(sa), cy + (d+16)*math.sin(sa))
# orbit direction arrow
b += f"<path d='M{cx+70},{cy-66} A95,95 0 0 1 {cx+92},{cy-10}' stroke='{P['coin']}' stroke-width='4' fill='none' marker-end='url(#ah)'/>"
b += f"<defs><marker id='ah' markerWidth='8' markerHeight='8' refX='4' refY='4' orient='auto'><path d='M0,0 L8,4 L0,8Z' fill='{P['coin']}'/></marker></defs>"
# asteroids and ufos
for (x, y, r) in ((60, 200, 22), (330, 690, 28), (80, 720, 18), (340, 250, 16)):
    b += f"<polygon points='{x-r},{y} {x-r*0.4},{y-r} {x+r*0.6},{y-r*0.8} {x+r},{y+r*0.1} {x+r*0.3},{y+r} {x-r*0.7},{y+r*0.8}' fill='#8d7b68'/>"
for (x, y) in ((300, 160), (60, 470), (220, 760)):
    b += f"<ellipse cx='{x}' cy='{y}' rx='24' ry='9' fill='{P['enemy']}'/><ellipse cx='{x}' cy='{y-7}' rx='11' ry='8' fill='#a9e6ff'/>"
b += f"<g opacity='0.8'>{coin(cx+150, cy-150)}{coin(cx+166, cy-138)}</g>"
files['03-orbit-guard'] = frame('03 · Orbit Guard', b, 'Tap anywhere = reverse orbit direction', 'Wave 7')

# 04 Rail Retreat ------------------------------------------------------------
b = ""
lanes = (95, 195, 295)
for lx in lanes:
    b += f"<line x1='{lx-26}' y1='90' x2='{lx-26}' y2='{H}' stroke='#6b5a4a' stroke-width='5'/><line x1='{lx+26}' y1='90' x2='{lx+26}' y2='{H}' stroke='#6b5a4a' stroke-width='5'/>"
    for y in range(100, H, 34):
        b += f"<rect x='{lx-34}' y='{y}' width='68' height='8' fill='#3e3428'/>"
# cart in middle lane near bottom, facing up (enemies come from top)
cx2, cy2 = 195, 650
b += f"<rect x='{cx2-36}' y='{cy2-20}' width='72' height='50' rx='6' fill='#6d7280'/><rect x='{cx2-36}' y='{cy2-20}' width='72' height='10' fill='#9aa0ad'/>"
b += f"<circle cx='{cx2-24}' cy='{cy2+32}' r='8' fill='#222'/><circle cx='{cx2+24}' cy='{cy2+32}' r='8' fill='#222'/>"
b += stick(cx2, cy2-8, P['player'], 0.9, gun=None)
b += f"<rect x='{cx2-4}' y='{cy2-62}' width='8' height='26' fill='{P['dim']}'/>"
for yy in (560, 500, 440):
    b += bullet(cx2, yy, cx2, yy-18)
b += f"<path d='M{cx2},{cy2+60} l0,40' stroke='{P['dim']}' stroke-width='3' stroke-dasharray='5 5'/>" + label(cx2, cy2+120, '◀ rolling backwards', P['dim'], 12)
# chasers
b += blob(195, 330, 26, P['enemy']) + blob(95, 260, 24, P['enemy']) + blob(295, 400, 22, P['enemy']) + blob(95, 180, 20, P['enemy'])
b += bat(295, 220, 1.1) + bat(195, 170, 0.9)
b += f"<rect x='270' y='520' width='50' height='26' rx='4' fill='#8a5a2b'/>" + label(295, 562, 'barricade', P['dim'], 11)
b += coin(95, 470) + coin(95, 500) + coin(95, 530)
# lane tap zones
for lx in lanes:
    b += f"<rect x='{lx-48}' y='{H-130}' width='96' height='40' rx='10' fill='#fff' opacity='0.06'/>"
b += label(W/2, 120, '512 m survived', P['text'], 15)
files['04-rail-retreat'] = frame('04 · Rail Retreat', b, 'Tap a lane (or swipe) to switch tracks', '⏱ 1.4x')

# 05 Wall Merge --------------------------------------------------------------
b = ""
b += f"<rect x='0' y='90' width='{W}' height='{H-90}' fill='#2c4a3a'/>"
for y in range(130, 620, 70):
    b += f"<path d='M20,{y} q10,-8 20,0' stroke='#3c6450' stroke-width='3' fill='none'/><path d='M300,{y+30} q10,-8 20,0' stroke='#3c6450' stroke-width='3' fill='none'/>"
# enemies marching down
for (x, y, r) in ((80, 180, 20), (200, 160, 24), (310, 210, 20), (140, 300, 22), (260, 340, 26), (335, 450, 20)):
    b += blob(x, y, r, P['enemy'])
b += bat(320, 300, 1.0) + bat(70, 380, 0.9)
b += f"<rect x='170' y='120' width='40' height='6' rx='3' fill='#000' opacity='.5'/><rect x='170' y='120' width='26' height='6' rx='3' fill='{P['good']}'/>"
# wall
wy = 610
b += f"<rect x='0' y='{wy}' width='{W}' height='60' fill='#8a8fa3'/>"
for x in range(0, W, 40):
    b += f"<rect x='{x+4}' y='{wy-18}' width='26' height='20' fill='#8a8fa3'/>"
for x in range(0, W, 48):
    b += f"<line x1='{x}' y1='{wy+30}' x2='{x}' y2='{wy+60}' stroke='#6d7286' stroke-width='2'/>"
b += f"<line x1='0' y1='{wy+30}' x2='{W}' y2='{wy+30}' stroke='#6d7286' stroke-width='2'/>"
b += f"<rect x='24' y='{wy+70}' width='{W-48}' height='10' rx='5' fill='#2a2f55'/><rect x='24' y='{wy+70}' width='{(W-48)*0.7:.0f}' height='10' rx='5' fill='{P['good']}'/>" + label(W/2, wy+96, 'WALL HP', P['dim'], 11)
# turret slots
slots = [39, 117, 195, 273, 351]
lv = [1, 2, None, 2, 3]
cols = {1: '#4fd1c5', 2: '#5b8def', 3: '#b06cff'}
for x, l in zip(slots, lv):
    b += f"<rect x='{x-30}' y='{wy-80}' width='60' height='60' rx='12' fill='#000' opacity='.3' stroke='#fff' stroke-opacity='.25' stroke-dasharray='5 4'/>"
    if l:
        b += f"<circle cx='{x}' cy='{wy-50}' r='20' fill='{cols[l]}'/><rect x='{x-4}' y='{wy-86}' width='8' height='24' fill='{cols[l]}'/>"
        b += f"<text x='{x}' y='{wy-44}' {FONT} font-size='15' font-weight='800' fill='#151a33' text-anchor='middle'>{l}</text>"
        b += bullet(x, wy-100, x, wy-118)
# drag arrow merging slot 2 into 4
b += f"<path d='M117,{wy-112} Q195,{wy-170} 265,{wy-112}' stroke='{P['coin']}' stroke-width='4' fill='none' stroke-dasharray='8 6' marker-end='url(#ah2)'/>"
b += f"<defs><marker id='ah2' markerWidth='8' markerHeight='8' refX='4' refY='4' orient='auto'><path d='M0,0 L8,4 L0,8Z' fill='{P['coin']}'/></marker></defs>"
b += label(195, wy-176, '2 + 2 → 3', P['coin'], 14)
# buy button
b += f"<rect x='120' y='{H-138}' width='150' height='40' rx='12' fill='{P['coin']}'/><text x='195' y='{H-112}' {FONT} font-size='16' font-weight='800' fill='#151a33' text-anchor='middle'>+ Turret  ●40</text>"
files['05-wall-merge'] = frame('05 · Wall Merge', b, 'Drag matching turrets together to merge', 'Wave 12')

# 06 Kite Knight -------------------------------------------------------------
b = ""
b += f"<rect x='0' y='90' width='{W}' height='420' fill='#273063'/>"
b += f"<circle cx='310' cy='190' r='38' fill='#ffe9a8' opacity='.8'/>"
b += f"<path d='M0,510 L60,420 L120,480 L200,390 L280,470 L340,410 L390,460 L390,510Z' fill='#1f2650'/>"
gy = 600
b += f"<rect x='0' y='{gy}' width='{W}' height='{H-gy}' fill='#3a2f4a'/><rect x='0' y='{gy}' width='{W}' height='10' fill='#5b4a6e'/>"
# knight mid-hop with sword arc
kx, ky = 120, 520
b += f"<path d='M{kx-30},{gy-6} Q{kx},{ky-120} {kx+40},{gy-6}' stroke='{P['dim']}' stroke-width='2' stroke-dasharray='5 6' fill='none'/>"
b += f"<g transform='translate({kx},{ky})'><rect x='-14' y='-30' width='28' height='34' rx='6' fill='{P['player']}'/><rect x='-12' y='-52' width='24' height='22' rx='6' fill='#c9d1e8'/><rect x='-8' y='-44' width='16' height='4' fill='#151a33'/>"
b += f"<line x1='-6' y1='4' x2='-8' y2='22' stroke='{P['player']}' stroke-width='6' stroke-linecap='round'/><line x1='6' y1='4' x2='10' y2='20' stroke='{P['player']}' stroke-width='6' stroke-linecap='round'/></g>"
b += f"<path d='M{kx+14},{ky-60} A60,60 0 0 1 {kx+60},{ky+10}' stroke='#fff' stroke-width='6' fill='none' opacity='.85'/><path d='M{kx+20},{ky-50} A50,50 0 0 1 {kx+52},{ky+4}' stroke='#fff' stroke-width='3' fill='none' opacity='.4'/>"
b += f"<line x1='{kx+12}' y1='{ky-24}' x2='{kx+50}' y2='{ky-58}' stroke='#e8ecff' stroke-width='5' stroke-linecap='round'/>"
# enemies: ground walkers and flyers
b += blob(180, gy-20, 20, P['enemy']) + label(180, gy+34, 'slime (hop over)', P['dim'], 11)
b += blob(290, gy-24, 24, P['enemy']) + blob(360, gy-18, 18, P['enemy'])
b += bat(250, 450, 1.2) + label(250, 430, 'bat (strike mid-hop)', P['dim'], 11) + bat(340, 380, 1.0)
b += f"<text x='{kx+90}' y='{ky-150}' {FONT} font-size='26' font-weight='900' fill='{P['coin']}'>COMBO x6</text>"
b += coin(60, gy-20) + coin(80, gy-34)
b += label(W/2, 140, '◀◀ enemies stream in from the right', P['dim'], 12)
files['06-kite-knight'] = frame('06 · Kite Knight', b, 'Tap = hop + slash   ·   hold = high hop', 'Stage 3')

for name, svg in files.items():
    with open(os.path.join(OUT, name + '.svg'), 'w') as f:
        f.write(svg)

# 00 core loop diagram -------------------------------------------------------
CW, CH = 900, 520
nodes = [("RUN", "auto-fire, steer,\nsurvive the swarm", 450, 110, P['player']),
         ("DIE", "overrun = run ends\n(30–120 seconds)", 760, 270, P['enemy']),
         ("UPGRADE", "spend coins: damage,\nfire rate, multiplier", 450, 430, P['coin']),
         ("REPEAT", "one tap restart,\nreach further", 140, 270, P['good'])]
s = f"<svg xmlns='http://www.w3.org/2000/svg' width='{CW}' height='{CH}' viewBox='0 0 {CW} {CH}'><rect width='100%' height='100%' fill='#0b0e1f'/>"
s += f"<defs><marker id='a' markerWidth='10' markerHeight='10' refX='5' refY='5' orient='auto'><path d='M0,0 L10,5 L0,10Z' fill='{P['dim']}'/></marker></defs>"
s += f"<text x='{CW/2}' y='270' {FONT} font-size='20' font-weight='700' fill='{P['text']}' text-anchor='middle'>The \"Shoot · Die · Repeat\" loop</text>"
s += f"<text x='{CW/2}' y='296' {FONT} font-size='14' fill='{P['dim']}' text-anchor='middle'>every idea in this pack uses it</text>"
arcs = ["M560,120 Q700,140 735,205", "M735,335 Q700,410 570,430", "M330,430 Q200,410 165,335", "M165,205 Q200,130 340,115"]
for d in arcs:
    s += f"<path d='{d}' stroke='{P['dim']}' stroke-width='3' fill='none' marker-end='url(#a)'/>"
for t, sub, x, y, c in nodes:
    s += f"<rect x='{x-105}' y='{y-50}' width='210' height='100' rx='18' fill='#1c2246' stroke='{c}' stroke-width='3'/>"
    s += f"<text x='{x}' y='{y-14}' {FONT} font-size='22' font-weight='800' fill='{c}' text-anchor='middle'>{t}</text>"
    for i, line in enumerate(sub.split('\n')):
        s += f"<text x='{x}' y='{y+12+i*18}' {FONT} font-size='14' fill='{P['text']}' text-anchor='middle'>{line}</text>"
s += "</svg>"
with open(os.path.join(OUT, '00-core-loop.svg'), 'w') as f:
    f.write(s)
print("ok", len(files) + 1)
