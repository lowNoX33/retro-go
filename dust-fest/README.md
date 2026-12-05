# DUST FEST

A festival brawler RPG for Roblox. It's the last night of the festival and
**DJ COSMIC WOMBAT** goes on at midnight. Round up your crew, survive the
weirdos, and hit the dance floor **right on time**.

## The game

- **Story:** find your boo (Jordan) in Camp Village, beat **Megaphone Guy** to free your
  lost cousin (Lil Ricky), break through to the Main Stage, beat **The Effigy**, and reach
  the dance floor.
- **Festival clock:** every run starts at 6:00 PM. The show is at midnight (about 15 real minutes).
  Your score depends on how close to midnight you reach the dance floor. Too early or too late costs points.
- **Enemies:** Drum Circle Hippies (bongo stun waves), Rogue Ravers (fast), Cardboard Bots
  (a guy in a robot suit who zaps you into an electric cage), plus two bosses.
- **Clingers:** people from high school chase you and latch on. Mash JUMP to shake them off.
- **Crazy art bikes:** a fish, a cupcake, a disco duck and a flower bike. They ride loops and run you over.
- **Tents:** Medic Tents heal you and are safe zones. The **Chill Tent** pulls you in, slows you
  down, and makes the clock run 3x faster (a trap, or a way to burn time if you're early).
- **EMS Eddie:** shows up when you're under 25% health, heals you, and wears a crazier outfit every visit.
- **Power-ups:** Energy Drink (speed), Glow Stick Nunchucks (2x damage), Funnel Cake (heal),
  Bass Cannon (blast everything nearby and shake off all clingers).
- **The Market** (just past the entrance, and a safe zone):
  - **Good Vibes Only** (Moonbeam): Healing Crystals, Sage Bundles (clingers can't find you),
    Macrame Shields (-35% damage), Funnel Cake, and the **Macrame Mystic** skin.
  - **Kandi Kid Corner** (Pixel): Energy Drinks, Glow Stick Nunchucks, Bass Cannons, and the **Scene Kid** skin.
  - Items go in your pockets. Use them any time with **Z X C V B N M** or by tapping the item bar.
- **Mr. Bartholomew's Typewritten Fortunes:** a man in a bowler hat types your fortune for 25 coins.
  You might get a blessing (speed, damage, 2x coins, *slower clock*, free item, jackpot) or a curse
  (heavy feet, half coins, old friends spot you from twice as far). Odds are posted at the booth and in
  the fortune window, because Roblox requires odds for paid random rolls. Edit them in `Config.Fortune`.
- **LED Flow Staff** (Game Pass): a glowing blue staff with a light trail. Each hit has a 15% chance to
  zap the enemy into a blue cage for 2 seconds. Tune it in `Config.FlowStaff`.
- **Progression:** XP, levels, coins, saved progress, Best Score on the leaderboard.

## How it makes money

All optional, none of it pay-to-win:

| Item | Type | What it does |
|---|---|---|
| Coin skins | coins | Panda Head DJ, Disco Cowboy, Trash Can Grump, Astronaut Raver |
| Banana Suit Guy, Glitter Unicorn Bro | Game Pass (Robux) | Premium skins |
| VIP Backstage Pass | Game Pass | VIP Lounge, gold [VIP] chat tag, +25% coins |
| 2x XP | Game Pass | Double XP forever |
| LED Flow Staff | Game Pass | Glowing blue weapon, same damage as the noodle, 15% chance per hit to zap an enemy frozen for 2s (bosses less) |
| Revive | Developer Product | Get back up right where you went down |
| Bag of Coins | Developer Product | +1000 coins |

## Play it in Roblox Studio (first time)

1. Install **Roblox Studio** (free) from https://create.roblox.com and log in.
2. Download `DustFest.rbxlx` from this folder and double-click it (or in Studio, **File > Open from File**).
3. Press **Play** (F5). The map builds itself when the game starts. Everything is made in code.
4. Open **View > Output**. If you see red error lines, copy them and paste them to Claude to fix.

While testing in Studio, anything that costs Robux unlocks for free so you can try it.
(It only lasts for that test.)

## Publish it

1. **File > Publish to Roblox**, then give it a name, description and genre.
2. **Turn on saving:** Home > **Game Settings > Security > Enable Studio Access to API Services**.
   (Saving works in the live game automatically. This switch is just for testing saves in Studio.)
3. Go to https://create.roblox.com > your experience > **Configure**: set it to **Public**, add an
   icon and thumbnails, and set the maturity questionnaire (aim for an all-ages or 9+ rating).

## Turn on the money (Game Passes and Developer Products)

1. On https://create.roblox.com, open your experience > **Monetization > Passes**. Create:
   `VIP Backstage Pass`, `2x XP`, `LED Flow Staff`, `Banana Suit Guy`, `Glitter Unicorn Bro`. Put each on sale and set a price.
2. **Monetization > Developer Products:** create `Revive` and `Bag of Coins`.
3. Copy each item's numeric ID. In Studio, open **ReplicatedStorage > Shared > Config** and paste the IDs:
   - `Config.GamePasses.VIP`, `Config.GamePasses.DoubleXP`, `Config.GamePasses.FlowStaff`
   - `Config.DevProducts.Revive`, `Config.DevProducts.CoinPack`
   - the `gamePass = 0` on the Banana and Glitter Unicorn lines in `Config.Skins`
4. Publish again.

Optional: paste music IDs from the Creator Store (Audio) into `Config.Music`.

## Enemy hit sounds

Each enemy makes its own noise when it hits you (ravers "WOOOO!", hippies grunt, Cardboard Bots... fart).
To pick the sounds:

1. In Studio: **View > Toolbox**, then switch the dropdown to **Audio**.
2. Search ("woo", "grunt", "fart", "beep") and click a sound to preview it.
3. Right-click the one you like > **Copy Asset ID**.
4. Open **ReplicatedStorage > Shared > Config**, find `Config.HitSounds`, and replace the `0` with the ID.
   You can list several IDs (`ids = { 123, 456 }`) and the game picks one at random each hit.

Sounds uploaded by **Roblox** itself always work in any game. Sounds from other creators might be private and play silently.

## Tweaking

Almost everything lives in `src/shared/Config.lua`: prices, enemy health and damage, the clock speed,
bike routes, tent spots, the headliner's name, and more.

## For developers

This is a [Rojo](https://rojo.space) project.

```
src/shared/   Config (shared settings)          -> ReplicatedStorage.Shared
src/server/   all game logic                     -> ServerScriptService.Server
src/client/   HUD, shop, bikes, show             -> StarterPlayerScripts.Client
```

- Rebuild the place file: `rojo build -o DustFest.rbxlx`
- Live-sync into Studio: `rojo serve` plus the Rojo Studio plugin
- Lint: `selene src` (uses `roblox_lite.yml`, a minimal list of Roblox globals)
- Format: `stylua src`

If you edit scripts inside Studio instead, those changes live in your Studio file, not in `src/`.
Pick one place to edit.

## Future ideas

- **Player-run booths:** players rent a market booth with coins, design items from preset parts and colors
  (no uploads), name them (run through Roblox's text filter), and sell them to other players for coins.
  The game takes a cut, which keeps the economy healthy. Real-Robux sales between players aren't possible
  directly in-game, so this runs on coins. Build it once the game has steady players.
