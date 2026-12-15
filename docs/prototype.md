# Western roguelite · Prototype brief

**Can a player feel like a quick-drawing cowboy in two to three minutes?** Give them room to dodge, make every shot a deliberate choice, and let each upgrade change how they approach the next fight.

## One run

Play one cowboy from a slightly tilted, top-down camera. Keep movement on a flat plane. Give the characters and frontier scenery enough depth to read at a glance without hiding enemies or loot.

1. Enter a room and clear two short waves. Move with **WASD**, aim with the **mouse**, **left-click** to fire the revolver, and dodge roll on a cooldown. Show health, cash, wave count, and dodge readiness.
2. Collect cash and items from defeated enemies. Show item rarity by name and color.
3. After each room, choose **one of three random upgrades** for free. Show exactly what each changes.
4. Between rooms, take a breather and spend cash at the shop, or head straight through the exit. No timer and no required purchase.
5. Clear the third room to win. Death ends the run immediately. Show the result and offer a quick restart.

## What carries over

Cash, items, and temporary upgrades expire when the run ends. Keep earned skill points and unlocked cowboy traits across runs and game restarts. Save a full skill tree for later.

## First playtest defaults

These are starting assumptions we can tune after playing.

- **Combat.** Space rolls in the movement direction. Start with a two-second cooldown, a fixed firing limit, and visible damage numbers. Test against one enemy that chases and one that telegraphs a ranged attack.
- **Pacing.** Aim for roughly 20 seconds per wave. Increase pressure across three linear rooms by mixing enemy types. Save branching doors for later.
- **Rewards.** Start with common and rare items. Draw temporary upgrades from a pool covering damage, movement speed, health, and dodge recovery. For the final pick, spend one earned skill point on one of three permanent cowboy traits so the reward matters after victory.

## First playable milestone

Build one room with movement, manual aim, shooting, dodging, and two waves. Play it before adding the shop or progression. Can a new player spot an incoming attack, roll clear, and land a return shot without an explanation?
