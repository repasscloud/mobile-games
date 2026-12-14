# Orbit Guard video scripts

`tool/make_videos.py` builds all three videos from these lines, with voice-over
from Kokoro, voice `af_heart` (the AI voice swoovr-marketing uses), run with
`~/Developer/kokoro-blog-reader`'s Python. Pick another Kokoro voice with
`OG_VOICE=bf_emma python3 tool/make_videos.py` (speed: `OG_VOICE_SPEED=1.1`). If
Kokoro isn't set up it falls back to macOS `say`. To use a human
voice-over instead, record each line to `store/video/vo/<id>.wav` (`main-1`…`main-9`,
`tap-1`…`tap-5`, `boss-1`…`boss-5`, in the order below) and the script uses
those recordings in place of the generated ones. Timings follow
whatever audio is there.

## 1. Main trailer: "Orbit Guard: One Tap. Save the Planet." (16:9, 76 s)

Layout: gameplay (9:16) on the left, and on the right the RePass Cloud mark
and title, with a text panel for each line of the voice-over.

| # | Footage | Panel heading | Panel lines | Voice-over |
|---|---|---|---|---|
| 1 | menu, demo orbit | Orbit Guard | One tap. Save the planet. | This is Orbit Guard. A one-tap arcade game where you protect a planet from everything space throws at it. |
| 2 | wave 1 | One tap to turn | Satellites fire on their own · Tap to reverse | Your satellite orbits the planet and fires on its own. Tap anywhere, and it reverses direction. That's the whole control. |
| 3 | mid waves | Five enemies | Rocks · Splitting rocks · Saucers · Comets · Shield drones | Rocks come straight in. Big rocks split. Saucers spiral, comets flash a warning before they strike, and shield drones can only be hit from behind. |
| 4 | boss | Mothership | Every fifth wave | Every fifth wave, the mothership arrives. It circles the planet and drops saucers. Take it down for a huge payout. |
| 5 | shop | Upgrade everything | Ten upgrades · Up to three satellites | Spend your coins on ten upgrades. Fire rate, damage, pierce, extra satellites, an automatic shockwave and more. |
| 6 | perfect wave | Perfect waves | Clear a wave without a hit · Multiplier climbs | Clear a wave without taking a hit, and your coin multiplier climbs. |
| 7 | skins | Make it yours | Planets · Satellites · Shots | Unlock new planets, satellite colours and shots. |
| 8 | iPad / tablet | Plays everywhere | Phones, tablets and foldables · No ads · No account · Plays offline (one bullet each) | It plays on phones, tablets and foldables. No ads, no account, and it works offline. |
| 9 | end card | ORBIT GUARD · One tap. Save the planet. | Google Play and App Store badges · repasscloud.com/products/orbit-guard | Orbit Guard. One tap. Save the planet. Free on Android and iOS. |

## 2. Short: "Just one tap?" (9:16, 23 s)

Full-screen gameplay with big captions.

1. Caption **ONE TAP.** VO: "One tap. That's all you get."
2. Caption **TAP = REVERSE** VO: "Your satellites fire on their own. Tap to reverse your orbit."
3. Caption **DON'T LET THEM LAND** VO: "Swing round to meet every rock, saucer and comet before it hits."
4. Caption **HOW FAR CAN YOU GO?** VO: "How many waves can you survive?"
5. End: **ORBIT GUARD**, store badges. VO: "Orbit Guard. Free on Android and iOS."

## 3. Short: "Beat the mothership" (9:16, 22 s)

1. Caption **WAVE 10** VO: "Wave ten. Here it comes."
2. Caption **THE MOTHERSHIP** VO: "The mothership circles your planet and drops saucers."
3. Caption **3 SATELLITES · SHOCKWAVE** VO: "Three satellites and an automatic shockwave. Upgrades matter."
4. Caption **BOSS DOWN** VO: "Bring it down, and bank the coins."
5. End: **ORBIT GUARD**, store badges. VO: "Orbit Guard. Free on Android and iOS."

## YouTube metadata

See `store/images/youtube/youtube-metadata.md`.
