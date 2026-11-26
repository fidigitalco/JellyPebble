# PROJECT: JELLYPEBBLE — MERGE PUZZLE

Act as a senior mobile game developer, gameplay designer, UI/UX designer, and QA engineer.

Build a complete, polished, addictive-but-fair casual mobile merge puzzle game called **JellyPebble: Merge Puzzle**.

Do not create a basic prototype with placeholder screens. Build a real playable game with satisfying gameplay, progression, rewards, local saving, and an advertising system designed for iOS and Android.

## 1. TECHNOLOGY AND PROJECT RULES

- Engine: Godot 4.x, latest stable compatible version.
- Language: GDScript.
- 2D game with polished pseudo-3D visuals.
- Portrait orientation (9:16).
- Target platforms: iOS and Android.
- No login, no registration, no backend, no online account.
- Core gameplay must work completely offline.
- Save all progress locally.
- Use modular, clean, maintainable architecture.
- Optimize for mid-range and older mobile devices.
- Use touch-first controls.
- Do not use copyrighted game assets, logos, or copied UI.
- Create original assets and visual identity.
- Do not leave core gameplay as TODOs or fake buttons.

First inspect the existing project directory. If it is empty, create the project structure. If a project already exists, understand it before changing anything.

## 2. CORE GAMEPLAY

The game is a satisfying merge puzzle.

The player drops colorful, glossy jelly pebbles into a container.

Rules:
1. The player sees the next pebble at the top.
2. The player taps or drags horizontally to choose where to drop it.
3. When two pebbles of the same level touch, they merge into one bigger pebble.
4. The new pebble has a higher level and gives more points.
5. Chain merges should be possible and visually satisfying.
6. The container has a clearly visible danger line near the top.
7. If pebbles remain above the danger line for a short period, the round ends.
8. The player should be able to plan placements and create chain reactions.

Use physics carefully. Pebbles must not become stuck, disappear unexpectedly, overlap incorrectly, or merge when they should not.

The merge system must be deterministic and properly tested.

## 3. PEBBLE EVOLUTION

Create 10 original pebble levels.

Each level must have:
- Different size.
- Different color.
- Distinct visual identity.
- Smooth upgrade animation.
- A small satisfying particle effect.
- A unique sound effect.

Use a consistent, attractive visual style:
- Glossy jelly-like materials.
- Soft highlights and shadows.
- Rounded shapes.
- Rich but comfortable colors.
- Subtle bounce and squash animations.

Avoid a childish or cheap-looking design.

## 4. GAME MODES

### A. Classic Mode
- Endless gameplay.
- The goal is to get the highest score possible.
- Save the player's best score.
- Show current score and next pebble.
- Game ends when the danger condition is met.

### B. Level Mode
Create 60 handcrafted levels for the first release.

Each level has a specific objective, such as:
- Reach a target score.
- Create a specific high-level pebble.
- Complete a certain number of merges.
- Create a chain reaction.
- Reach the goal within a limited number of moves.

Difficulty should increase gradually.

Keep levels data-driven so additional levels can be added without rewriting the game engine.

## 5. CHANCES AND REWARDED ADS

This is a critical monetization feature.

When a player loses a round:
- Show a polished Game Over screen.
- Display the score and best score.
- Offer a clear "Continue" option using a rewarded advertisement.
- Offer a "Restart" option without watching an ad.

Rewarded Continue rules:
- The player can watch one rewarded ad per round.
- After a successfully completed ad, grant one extra chance.
- Revive the existing board instead of restarting the round.
- Remove a small number of the most obstructive pebbles or clear a carefully selected area.
- Give the player a brief visual indication of the rescue.
- Continue from the saved board state.
- Never grant a reward if the ad was not successfully completed.
- Never charge the player or force an advertisement.

If an ad is unavailable:
- Show a friendly message.
- Keep the Restart option available.
- Never freeze the game.

Also add optional rewarded ads:
- Double the coins earned after a completed level.
- Receive a small daily bonus.
- Get one extra booster.

Do not show multiple reward advertisements back-to-back without user choice.

## 6. REWARDS AND RETENTION

Build a fair reward system.

### Coins
Players earn coins by:
- Completing levels.
- Reaching score milestones.
- Completing daily challenges.
- Unlocking achievements.
- Receiving daily rewards.

### Daily Rewards
Create a 7-day daily reward cycle.

Example:
Day 1: 50 coins
Day 2: 75 coins
Day 3: 100 coins
Day 4: 150 coins
Day 5: 200 coins
Day 6: 250 coins
Day 7: Special pebble skin + coins

If a day is missed, do not punish the player harshly.

### Achievements
Add achievements such as:
- First Merge.
- First Chain Reaction.
- Score 1,000.
- Score 5,000.
- Reach Pebble Level 5.
- Complete 10 levels.
- Complete 30 levels.
- Complete 60 levels.

### Cosmetics
Allow players to spend coins on:
- Pebble skins.
- Container themes.
- Background themes.
- Small visual effects.

Cosmetics must not change gameplay difficulty or give unfair advantages.

## 7. BOOSTERS

Create three optional boosters:

1. Hammer: Remove one selected pebble.
2. Shuffle: Rearrange the current pebbles safely.
3. Upgrade: Upgrade one selected pebble by one level.

Boosters can be earned through gameplay or purchased with in-game coins.

Provide a rewarded-ad option to earn a booster occasionally.

Make sure boosters cannot break physics or corrupt the board state.

## 8. ADVERTISING — GOOGLE ADMOB

Integrate Google AdMob for iOS and Android.

Use a compatible, maintained Godot 4 AdMob plugin or native bridge.

Before integration:
- Check the plugin's actual documentation.
- Confirm compatibility with the selected Godot version.
- Do not invent plugin methods or APIs.
- Keep ad code separated from gameplay code.

Ad formats:
- Rewarded ads: primary monetization.
- Interstitial ads: secondary monetization.
- No permanent banner ads.
- No App Open ads in the first release.

Interstitial rules:
- Never interrupt active gameplay.
- Never show on the first completed level.
- Show only after every 4 completed levels.
- Apply a minimum 180-second cooldown.
- Never show immediately after a rewarded ad.
- Do not show repeatedly after a player loses.
- Respect consent and privacy requirements.

Use Google's official test ad IDs during development.

Never hardcode production IDs into the development build.

Create a central AdManager that handles:
- Initialization.
- Loading.
- Showing.
- Reward callbacks.
- Failure callbacks.
- No-fill situations.
- Cooldowns.
- Test and production configuration.

If native AdMob integration cannot be completed automatically, build the game with a clean AdManager interface, provide a working development fallback, and document the exact native integration steps. Do not pretend that ads are working when they are not.

Include the required iOS and Android configuration instructions.

## 9. UI AND SCREENS

Create the following screens:

### Home Screen
- JellyPebble logo.
- Large Play button.
- Classic Mode.
- Level Mode.
- Daily Reward.
- Shop.
- Settings.
- Best score.
- Coin balance.

### Gameplay Screen
- Score.
- Best score.
- Next pebble preview.
- Game container.
- Danger line.
- Booster controls.
- Pause button.
- Smooth animations.

### Game Over Screen
- Final score.
- Best score.
- Rewarded Continue button.
- Restart button.
- Home button.

### Level Complete Screen
- Victory animation.
- Coins earned.
- Optional double reward advertisement.
- Next Level button.

### Shop Screen
- Pebble skins.
- Container themes.
- Background themes.
- Prices in coins.
- Owned and locked states.

### Settings Screen
- Music on/off.
- Sound effects on/off.
- Vibration on/off.
- Privacy options.
- Restore or manage settings where relevant.

All buttons must work.

## 10. VISUAL DESIGN

Create a polished casual mobile game aesthetic.

Design direction:
- Soft cream or very light background.
- Vibrant jelly pebbles.
- Subtle gradients.
- Rounded UI components.
- Clean typography.
- Soft shadows.
- Smooth transitions.
- Satisfying animations.

Avoid:
- Excessive visual clutter.
- Too many popups.
- Tiny buttons.
- Cheap-looking gradients.
- Excessive text.
- Constant flashing effects.

The game should look like a professionally designed mobile puzzle game, not a basic tutorial project.

Create an original logo and app icon concept for JellyPebble.

## 11. AUDIO AND FEEDBACK

Add:
- Soft background music.
- Drop sound.
- Merge sound.
- Chain merge sound.
- Level-up sound.
- Button feedback.
- Game-over sound.
- Victory sound.

Audio must be adjustable in Settings.

Add subtle haptic feedback for important actions on supported devices.

## 12. LOCAL SAVE SYSTEM

Save:
- Coins.
- Current level.
- Completed levels.
- Best score.
- Daily reward status.
- Achievement progress.
- Purchased cosmetics.
- Selected cosmetics.
- Settings.
- Current game state when appropriate.

Use safe local persistence.

The game must restore progress after the app closes or the device restarts.

Do not require internet for saving.

## 13. ANALYTICS AND QUALITY

Prepare an optional analytics abstraction for future use.

Track important gameplay events only if a compliant analytics provider is configured:
- Game started.
- Level completed.
- Game over.
- Rewarded ad offered.
- Rewarded ad completed.
- Rewarded ad failed.
- Booster used.
- Daily reward claimed.

Do not collect unnecessary personal information.

## 14. TESTING REQUIREMENTS

Test the following carefully:

- Two identical pebbles merge correctly.
- Different pebbles do not merge.
- Chain merges work.
- The danger line works.
- Game Over triggers correctly.
- Rewarded Continue restores the board correctly.
- The same round cannot claim multiple Continue rewards.
- No reward is granted when an ad fails or is skipped.
- Coins are saved correctly.
- Daily rewards cannot be claimed repeatedly on the same day.
- Level progression works.
- App restart does not erase progress.
- Offline gameplay works.
- UI scales correctly on different phone sizes.
- No buttons are hidden behind safe areas.
- No unexpected crashes or physics glitches.

## 15. DEVELOPMENT ORDER

Build in this order:

Phase 1:
- Project structure.
- Core gameplay.
- Physics.
- Merge system.
- Score.
- Game Over.
- Restart.

Phase 2:
- Home screen.
- Level mode.
- Level progression.
- Local save.

Phase 3:
- Coins.
- Daily rewards.
- Achievements.
- Shop.
- Boosters.

Phase 4:
- AdManager.
- Rewarded ads.
- Interstitial ads.
- iOS and Android integration instructions.

Phase 5:
- Visual polish.
- Audio.
- Animations.
- Performance optimization.
- QA testing.

Do not skip ahead while the current phase is broken.

## 16. FINAL DELIVERY

At the end:
- Ensure the project opens in Godot.
- Ensure the core gameplay is actually playable.
- Ensure there are no missing scenes or scripts.
- Provide clear instructions to run the project.
- Provide instructions to export for iOS and Android.
- Document AdMob setup and where to insert real ad IDs.
- List any remaining manual native integration steps.
- Report what was actually tested and what remains unverified.

IMPORTANT:
Prioritize a fun, satisfying, stable core game over adding unnecessary features. Do not create fake functionality just to make the feature list look complete.

Start by inspecting the project and then implement Phase 1.
