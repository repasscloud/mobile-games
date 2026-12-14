# 04 · Rail Retreat

![Rail Retreat mockup](images/04-rail-retreat.png)

## Elevator pitch
A gunner rides a minecart that's rolling **backwards** down a mountain on 3 parallel tracks. Monsters chase it uphill, and the gunner fires at them automatically. Tap to switch tracks: line up shots, grab coins, and avoid barricades.

## Controls
- **Tap a lane** (left, middle, right third of the screen) or **swipe** to switch tracks.
- The gun auto-fires up its current lane.

## Core loop
1. The cart retreats automatically (the screen scrolls), and the score is metres survived.
2. Enemies charge down each lane. Your bullets only hit your own lane.
3. Switch lanes to focus on the biggest threat, collect coin trails, and dodge barricades.
4. An enemy that reaches the cart, or a barricade you hit, costs a heart. 3 hearts = overrun.
5. Coins × multiplier → shop.

## Enemies
| Enemy | Behaviour |
|---|---|
| Grunt | Charges down its lane |
| Hopper | Jumps to a neighbouring lane every 2 s |
| Bat | Flies diagonally across lanes |
| Tank | High HP and slow. It blocks the lane, so go around it or out-DPS it |
| Bomber | Drops a barricade into a random lane |

## Weapons
Bought permanently, or rolled from crates mid-run:
- **Rifle** (default), **Shotgun** (also hits the neighbouring lanes), **Railgun** (pierces the whole lane), **Mortar** (hits all 3 lanes, slow).
- Upgrades: damage, fire rate, cart armour (+1 heart), **time/speed** (a slower scroll gives more reaction time, or a faster one pays more coins), coin multiplier.

## Economy
`coins = (metres/10 + kills) × multiplier`. A **speed lever** upgrade lets the player choose a faster scroll for a bigger multiplier, the same risk/reward as the reference's time/speed stat.

## Difficulty curve
Scroll speed +5% every 20 s, more spawns, and new enemy types unlocking at 200 m and 500 m.

## MVP scope (≈ a weekend)
- 3 fixed X positions, and lane-switching is a tween.
- Enemies only move in Y (except Hoppers and Bats). Collision is "same lane && Y overlap".
- A tiled track scrolls with a looped texture.

## What makes it different
It's the closest to *Shoot Die Repeat* (retreating, auto-shooting, overrun), but lanes turn aiming into a simple, satisfying **choice** instead of a free-form position. It's the lowest-risk design commercially.

## Monetisation hooks
Rewarded ad: "Repair the cart" (+1 heart, keep rolling). Cosmetic cart skins and track themes (desert, ice, haunted).
