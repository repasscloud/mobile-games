# 05 · Wall Merge

![Wall Merge mockup](images/05-wall-merge.png)

## Elevator pitch
A castle wall sits at the bottom of the screen with 5 turret slots. Waves of monsters march down toward it. Buy turrets with coins *during* the run and **drag two identical turrets together to merge** them into a stronger one. Hold the wall as long as you can.

## Controls
- **Tap "+ Turret"**: buy a level-1 turret into a random empty slot (the cost rises each time).
- **Drag** a turret onto another of the same level to merge them (1 + 1 → 2).
- Turrets aim and fire on their own.

## Core loop
1. Enemies walk down. Turrets auto-target the nearest enemy.
2. Kills drop coins, which you spend immediately on more turrets.
3. Merge to free up slots and grow your power. Slots are the constraint.
4. Enemies that reach the wall damage it. The run ends when the wall falls.
5. Run coins (a share of the run's earnings × multiplier) → permanent shop.

## Turret tiers (by colour)
| Tier | Colour | Effect |
|---|---|---|
| 1 | Teal | Single shot |
| 2 | Blue | Double shot |
| 3 | Purple | Piercing shot |
| 4 | Red | Splash damage |
| 5 | Gold | Rapid-fire + chain lightning |

## Enemies
Walkers, runners, shielded knights (immune from the front for 1 s), flyers that skip the wall and hit the turrets directly, and a siege golem every 10 waves.

## Permanent upgrades
- Starting turret level (start with a tier-2)
- Wall HP
- Turret cost discount
- **Lucky merge**: a chance to skip a tier
- **Coin multiplier**
- **Sixth slot**

## Economy
Two currencies:
- **Run coins**: spent inside the run on turrets. They reset each run.
- **Gold**: run coins × multiplier, converted at the end of the run. Gold buys the permanent upgrades.

## MVP scope (≈ 1 week)
- 5 slot positions, and each turret is `{level}`.
- Merge logic: on drop, `if target.level == src.level → target.level++`.
- Targeting: the nearest enemy within range, plus straight projectiles.

## What makes it different
It mixes the "merge" genre (huge on mobile) with endless wave pressure. The player is busy with their thumb while the action is automatic, the same "always shooting" feel as the reference.

## Monetisation hooks
Rewarded ad: "Free tier-3 turret" or "Rebuild the wall". Cosmetics: castle themes and turret skins.
