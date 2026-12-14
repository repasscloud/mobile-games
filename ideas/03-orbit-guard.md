# 03 · Orbit Guard

![Orbit Guard mockup](images/03-orbit-guard.png)

## Elevator pitch
Protect a tiny planet. A single satellite orbits it and fires outward automatically. Asteroids and invaders converge from every direction. **Tap to reverse the orbit**: that's the whole control scheme.

## Controls
- **Tap anywhere**: reverse the satellite's orbit direction.
- (Upgrade) **Hold**: a short orbit-speed boost that costs energy.

## Core loop
1. The satellite circles at a fixed radius and fires outward (away from the planet).
2. Enemies spawn at the screen edges and head for the planet.
3. Choosing *which way to orbit* is the whole skill: get to the next threat first.
4. The planet has an HP ring. It's overrun when the ring empties.
5. Coins × multiplier → shop → next wave.

## Enemies
| Enemy | Behaviour |
|---|---|
| Rock | Slow, straight line |
| Big rock | Splits into 2 rocks |
| Saucer | Curves in a spiral |
| Comet | Very fast; a red line on screen warns of it 1 s ahead |
| Shield drone | Can only be hit from behind, so you have to orbit past it |

## Upgrades
- **Extra satellite**: 2 → 3 satellites, evenly spaced (a big power spike)
- Fire rate, damage, bullet pierce
- **Orbit speed**
- **Planet HP / regen**
- **Coin multiplier**
- **Shockwave**: auto-blasts every 20 s

## Economy
Base coins per kill × multiplier. A **perfect wave** (no planet damage) adds +1x to the multiplier for the next wave.

## Difficulty curve
Waves of increasing size, with a 3 s breather between them. Every 5th wave is a boss: a mothership that circles the planet and drops saucers.

## MVP scope (≈ a weekend)
- The satellite's position is `centre + r·(cos θ, sin θ)`, with `θ += dir·speed·dt`.
- Enemies move toward the centre, and collision is circle vs circle.
- This is the **best first prototype**: it exercises every shared system (spawner, auto-weapon, economy, shop, save) with almost no game-specific code.

## What makes it different
It's the purest one-tap version of the genre. That makes it very readable for casual players, and it's ideal for short ad-supported sessions.

## Monetisation hooks
Rewarded ad: "Emergency shield" (revive with full HP). Cosmetics: planet and satellite skins, bullet colours.
