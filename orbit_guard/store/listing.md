# Orbit Guard store listing

The text between `<!-- name -->` markers is checked against store limits by
`python3 tool/check_store_text.py`. Language: English (Australia), plus
English (US) and English (UK) with the same text.

## Shared

| Field | Value |
| --- | --- |
| App name | Orbit Guard |
| Developer | RePass Cloud Pty Ltd |
| Bundle / package ID | `com.repasscloud.orbitguard` |
| Category | Games → Arcade (Play); Games, with Action and Casual as subcategories (App Store; Apple has no Arcade games subcategory) |
| Price | Free. No in-app purchases, no ads |
| Privacy policy URL | https://repasscloud.com/legal/games-privacy/ |
| Terms of use / EULA URL | https://repasscloud.com/legal/games-terms/ |
| Marketing / website URL | https://repasscloud.com/products/orbit-guard/ |
| Support URL | https://repasscloud.com/contact/ |
| Support email | hello@repasscloud.com |
| Contact website | https://repasscloud.com |

## Version numbers (first release)

Both stores read them from `pubspec.yaml`: `version: 1.0.0+1`, which is
`<version>+<build>`. Flutter writes them into each build; never type them into
Xcode or Gradle by hand.

| | Shown to players | Internal build number |
| --- | --- | --- |
| **App Store (iOS)** | Version `1.0.0` (`CFBundleShortVersionString`): type this into the version field in App Store Connect | Build `1` (`CFBundleVersion`): comes with the upload; you pick it under Build |
| **Google Play (Android)** | Version name `1.0.0` | Version code `2` (frk raised the build after iOS used 1) |
| **Play Console release name** | `1.0.0 (2)` (Play suggests this from the bundle) | |

Rules when you upload again:

- **Same version, new build** (a rejected or fixed upload before release):
  raise only the build, e.g. `1.0.0+2`. App Store Connect refuses a build
  number it has already had for that version.
- **Google Play version code** must go up with every upload to any track
  (internal, closed, open or production), and a used code can never be
  reused, even if that release was discarded. So `+1` works only if no bundle
  has been uploaded to this app in Play Console before. If one has, use the
  next number.
- **Next release:** raise the version and keep the build climbing, e.g.
  `1.0.1+2` for a fix or `1.1.0+2` for new features. Using one build counter
  for both stores keeps them in step.

Build commands:

```sh
flutter build ipa                 # iOS: build/ios/ipa/*.ipa, upload with Transporter
frk release v1.0.0 android        # Android: signed AAB in dist/, verified and tagged
```

For Android, never upload a bundle from a plain `flutter build appbundle`: it is
signed with the debug key, and Play rejects it. Only `frk release` signs with
the upload key (`~/.config/flutter-release/orbit-guard/android-signing.env`,
created once by `frk keys init android`; back up the keystore and its
passwords off this Mac). iOS 1.0.0 used build 1, so frk raises the build to
`1.0.0+2`, and the first Play version code is **2**. That is fine: a version
code only has to be new to Play.

If `flutter build ipa` fails with `exportArchive Copy failed`, Homebrew's
rsync is first on PATH (Xcode's export can't use it). Build with it left out:

```sh
env PATH="$(dirname "$(which flutter)"):/usr/bin:/bin:/usr/sbin:/sbin" flutter build ipa
```

Upload `build/ios/ipa/orbit_guard.ipa` with the Transporter app (drag in,
Deliver), or open `build/ios/archive/Runner.xcarchive` in Xcode → Distribute
App → App Store Connect. `ITSAppUsesNonExemptEncryption = NO` is in
Info.plist, so there is no export compliance question per build.

## Google Play

**App name** (max 30)

<!-- play-title -->
Orbit Guard
<!-- /play-title -->

**Short description** (max 80)

<!-- play-short -->
One tap to reverse your orbit. Blast the waves, beat the mothership, upgrade.
<!-- /play-short -->

**Full description** (max 4000)

<!-- play-full -->
Protect the planet with one tap.

Your satellites orbit the planet and fire outward on their own. Rocks, saucers, comets and drones close in from every side. Tap anywhere to reverse direction and swing your guns to meet each threat before it lands. Easy to learn, hard to put down.

★ ONE-TAP ARCADE ACTION
Tap to reverse your orbit. That's the whole control scheme, until you unlock hold-to-boost.

★ FIVE KINDS OF ENEMY
• Rocks that come straight at you
• Big rocks that split in two
• Saucers that spiral in
• Comets that flash a warning, then strike fast
• Shield drones that can only be hit from behind

★ A BOSS EVERY FIFTH WAVE
The mothership circles your planet and drops saucers. Bring it down for a huge coin payout.

★ UPGRADE YOUR DEFENCES
Spend coins between runs on ten upgrades: fire rate, damage, pierce, orbit speed, planet HP, regeneration, coin multiplier, extra satellites, an automatic shockwave and orbit boost.

★ CHASE THE PERFECT WAVE
Clear a wave without taking a hit and your coin multiplier climbs for the next one.

★ SKINS
Unlock new planets, satellite colours and shot colours.

★ PLAYS EVERYWHERE
Portrait on phones, any orientation on tablets and open foldables, and it adapts live when you fold or unfold.

★ NO STRINGS
No account. No ads. No in-app purchases. No tracking. Your progress is saved on your device, and the game plays offline.

Every graphic, sound effect and the music in Orbit Guard is generated by the game's own code.

Made in Australia by RePass Cloud.
<!-- /play-full -->

**Tags** (pick up to 5 in Play Console): Arcade, Casual, Shooter, Space, Offline.

### Play Console: App content answers

- **Privacy policy:** https://repasscloud.com/legal/games-privacy/
- **Ads:** No, the app does not contain ads.
- **App access:** All functionality is available without special access.
- **Content rating (IARC questionnaire):** Category is Game. Violence:
  cartoon/fantasy only (shooting rocks and alien ships, no people, no blood).
  No sexual content, language, drugs, gambling or simulated gambling. No user
  interaction, no sharing of location or personal information, no digital
  purchases. Expected: PEGI 3 / Everyone / ACB G.
- **Target audience:** 13 and over is the simplest choice. Selecting under-13
  age groups brings Families policy requirements. The game would pass them
  today (no data collection, no ads), but future leaderboards would then need
  Families-compliant moderation.
- **News app:** No.
- **Data safety:**
  - Does your app collect or share any of the required user data types? **No.**
  - Data is not collected and not shared. (Progress is stored only on the
    device. Google's guidance: data processed only on device is not "collected".)
  - Revisit before shipping leaderboards: you would then declare **User IDs**
    (random app-generated identifier) and **App activity: other user-generated
    content** (player name and score), collected, not shared, used for app
    functionality, and not optional once submitted. Add a deletion request
    route (email).
- **Government app / financial features / health:** No.

### Play Console: Store settings

- App category: Game → Arcade
- Email: hello@repasscloud.com
- Website: https://repasscloud.com/products/orbit-guard/

## Apple App Store

**Name** (max 30)

<!-- ios-name -->
Orbit Guard
<!-- /ios-name -->

**Subtitle** (max 30)

<!-- ios-subtitle -->
One-Tap Space Defence Game
<!-- /ios-subtitle -->

**Promotional text** (max 170)

<!-- ios-promo -->
One planet. One satellite. Endless threats. Reverse your orbit, destroy incoming enemies, unlock powerful upgrades and see how long you can survive!
<!-- /ios-promo -->

**Keywords** (max 100, comma separated, no spaces needed). Words in the name
and subtitle (orbit, guard, one, tap, space, defence, game) are already indexed,
so they are left out here. en-AU and en-GB use this list. en-US uses the same
list with `defense` swapped for `defence`, so each storefront also matches the
other spelling.

<!-- ios-keywords -->
arcade,shooter,planet,asteroid,survival,offline,alien,satellite,reflex,boss,defense,ufo,galaxy,tap
<!-- /ios-keywords -->

**Description** (max 4000)

<!-- ios-description -->
Your planet is under attack. How long can you protect it?

Orbit Guard is a fast-paced space arcade game where a single tap can mean the difference between survival and destruction.

Command an orbiting satellite, defend your planet against waves of incoming enemies and build an increasingly powerful planetary defence system. Your satellite fires automatically. Your job is to make sure it's in the right place at the right time.

Simple to learn. Challenging to master.

ONE TAP TO DEFEND

Tap anywhere to reverse your satellite's orbit. Intercept incoming threats, anticipate enemy movements and react before they reach your planet. Every decision counts.

SURVIVE THE INVASION

Face increasingly challenging waves of enemies, each with its own behaviour.

• Asteroids hurtling towards your planet
• Massive rocks that split into smaller fragments
• Alien saucers spiralling through your defences
• High-speed comets with little warning
• Shielded drones that demand precise positioning

BATTLE THE MOTHERSHIP

Every fifth wave brings a powerful enemy mothership. Defend your planet while it circles overhead and releases reinforcements. Can you survive the encounter?

BUILD YOUR ULTIMATE DEFENCE

Earn coins and invest in permanent upgrades between runs.

• Deploy additional satellites
• Increase firing speed and damage
• Unlock piercing projectiles
• Improve orbital speed
• Strengthen your planet and regenerate health
• Unleash devastating shockwaves
• Unlock an energy-powered orbital boost
• Increase your coin multiplier

MASTER THE PERFECT WAVE

Complete waves without taking damage to increase your rewards. Build your multiplier, earn more coins and push further with every attempt.

MAKE IT YOUR OWN

Unlock new planets, satellite colours and projectile colours using coins earned through gameplay. Create a defence system that's uniquely yours.

PLAY ANYWHERE

• Simple one-tap controls
• Fast-paced arcade action
• Permanent upgrades and progression
• Challenging boss encounters
• Unlockable cosmetic customisations
• Locally saved progress and high scores
• Offline gameplay

Whether you have a minute to spare or you're determined to beat your personal best, there's always another wave waiting.

One planet. One mission. Protect it at all costs.
<!-- /ios-description -->

**What's New:** see `store/release-notes.md`.

### App Store Connect answers

- **Age rating:** Cartoon or Fantasy Violence: Infrequent/Mild. Everything else
  None. No unrestricted web access (links open Safari outside the app). No
  user-generated content in 1.0.0. Expected rating: **4+**.
- **App Privacy ("nutrition label"):** **Data Not Collected.**
  - For leaderboards later: Identifiers → User ID (not linked to identity, not
    used for tracking) and User Content → Gameplay Content / Other (player name,
    score), App Functionality.
- **Tracking (ATT):** No. The app does not track.
- **Encryption export compliance:** uses only standard encryption in the OS
  (HTTPS when links open in Safari). Answer "No" to proprietary encryption, or
  add `ITSAppUsesNonExemptEncryption = NO` to Info.plist.
- **Sign-in required for review:** No.
- **Review notes:** "Single-tap arcade game. Tap anywhere during play to
  reverse orbit direction. No account, no network features, no ads. The
  'Emergency Shield' revive on the results screen is free in this version."
  - From the first version with cheat codes, also say where they are entered
    (Settings → Enter code), that they only give free in-game coins and
    cosmetic skins, and list every code. Paste the codes in App Store Connect
    only; never commit them here.
- **Copyright:** `2026 RePass Cloud Pty Ltd` (App Store Connect adds the ©)
- **Category:** Games. Subcategories: Action, Casual.

### App Store Connect upload checklist (1.0.0)

1. **Build:** `flutter build ipa` (version 1.0.0, build 1, from `pubspec.yaml`
   `1.0.0+1`), upload with Transporter or Xcode Organizer. Raise the build
   number (`+2`, `+3` …) for every further upload of 1.0.0.
2. **App Information:** name `Orbit Guard`, subtitle (above), category Games →
   Action and Casual, content rights (no third-party content), age rating 4+.
3. **Pricing and Availability:** Free, all territories.
4. **App Privacy:** privacy policy URL, then Data Not Collected.
5. **Version page** (App Store tab → iOS App, left sidebar; it may first say
   `1.0 Prepare for Submission`): set **Version** to `1.0.0`. It must match
   the build's version exactly, or the build won't be offered under Build.
   On the same page: promo text, description, keywords, support URL and
   marketing URL (Shared table), copyright, What's New (not shown for a first
   release).
6. **Previews and screenshots** (files in `store/images/README.md`):
   - iPhone 6.9": preview `store/video/app-preview-iphone.mp4`, screenshots `iphone-6.9/`
   - iPhone 6.5" and 6.3" (if App Store Connect lists them): `iphone-6.5/`, `iphone-6.3/`
   - iPhone Duo outer and inner: `iphone-duo-outer/`, `iphone-duo-inner/`
     (optional now, required for builds made with the iOS 27.1 SDK from April 2027)
   - iPad 13": preview `store/video/app-preview-ipad.mp4`, screenshots `ipad-13/`
   - Creative assets (product page header and search results): the universal
     asset, or the separate header and search results files, in
     `app-store/creative/`
   Order: gameplay, boss, upgrades, skins, menu. Set the preview poster frame
   to a moment with the caption on screen.
7. **App Review:** sign-in not required, review notes (above), contact details.
8. **Build:** select build 1 (1.0.0), answer export compliance, then Add for Review.

## Screenshot and graphic checklist

Generated by `tool/store_assets.py` into `store/images/`. See
`store/images/README.md` for which file goes in which slot.
