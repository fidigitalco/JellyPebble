# Ads (AdMob): setup and release checklist

JellyPebble uses **rewarded ads only**. There are no banners, no app-open ads and no interstitials. Interstitial support exists behind `AdConfig.INTERSTITIALS_ENABLED`, which is **off**.

## Where rewarded ads appear

The player always chooses to watch; no ad ever starts on its own.

| Placement | Reward | Limit |
|---|---|---|
| Game over → **Continue** | Clears the pebbles above the danger line plus a few of the highest ones and resumes the same board. In Level Mode, if the round ended by running out of drops, the reward is **+5 drops** instead. | 1 per round |
| Level complete → **Double coins** | Pays the level's coins again | 1 per level clear |
| Booster offer → **Free booster** | +1 of that booster | 3 per day |
| Daily reward → **Bonus** | +50 coins | 1 per day, after the daily reward is claimed |

The reward is granted only from the SDK's *user earned reward* callback. Skipped, failed or unavailable ads give nothing and show a short friendly note; Restart, Next and Close always keep working. A second ad request within 2 seconds of the previous one closing is refused, so ads never play back-to-back.

## Code map

| File | Role |
|---|---|
| `scripts/autoload/ads.gd` (`Ads`) | AdManager: consent (UMP), SDK initialization, loading with retry back-off, showing, reward and failure callbacks |
| `scripts/core/ad_config.gd` | Ad unit IDs, test vs. production selection, per-day limits |
| `scripts/ui/dev_ad_overlay.gd` | Desktop-only **SIMULATED** ad, so reward flows can be tested without a phone. It is never used on iOS or Android. |
| `addons/admob/` | Poing Studios Godot AdMob plugin **v5.1.0** (MIT), with the native iOS and Android libraries for Godot 4.7.2 |

### Test IDs vs. production IDs

- Every build uses **Google's official test ad units** unless the export preset has the custom feature tag `store`.
- The **iOS Store** and **Android Store** presets set `store` and use `AdConfig.PROD_REWARDED`.
- As a result, development builds never show real ads, and store builds never show test ads.
- The AdMob **App IDs** (the `~` form) are in Project Settings → `admob/general/{ios,android}/app_id`. The plugin writes them to Info.plist (`GADApplicationIdentifier`) and to AndroidManifest.

| | iOS | Android |
|---|---|---|
| App ID | `ca-app-pub-2161868508556527~6297003854` | `ca-app-pub-2161868508556527~9398196959` |
| Rewarded unit (production) | `ca-app-pub-2161868508556527/3215931986` | `ca-app-pub-2161868508556527/6717348248` |

## To do in the AdMob console (owner)

1. **Create the iOS rewarded ad unit** and paste its ID into `scripts/core/ad_config.gd` → `PROD_REWARDED["iOS"]`. Until then, a **store** iOS build has ads disabled. That is safe, but it earns nothing.
2. **Privacy & messaging → create messages** for both apps:
   - **European regulations (GDPR)** consent message. This is required to serve ads in the EEA, the UK and Switzerland.
   - **IDFA explainer** (iOS, optional). This makes the SDK show Apple's tracking prompt (ATT). Before enabling it, add `NSUserTrackingUsageDescription` back to `application/additional_plist_content` in both iOS presets, upload a new build, and change App Privacy to "used for tracking" for Device ID and Advertising Data. It was removed in build 9 because the app does not track and App Store Connect requires the two to match.
   - Right now the device log shows *"no form(s) configured for the input app ID"*. The game handles this case and still initializes ads.
3. **app-ads.txt:** add the line AdMob gives you to `https://<your-site>/app-ads.txt`, and set that site as the developer website in App Store Connect and Google Play.
4. **Link the apps to the stores** in AdMob once they are published.

## App Store / Google Play forms

- **App Store privacy labels:** declare the data the Google Mobile Ads SDK collects: device ID / advertising data, product interaction, diagnostics, and coarse location for ads. Google publishes an *iOS data disclosure* guide for this. The game itself collects nothing; saves are local only.
- **Google Play Data safety:** declare advertising ID collection by the Ads SDK.
- **Age rating:** ads are present.

## Building

- **iOS (device test):** `tools/deploy_ios.sh`. It uses test ads. The plugin adds GoogleMobileAds and UMP through Swift Package Manager automatically.
- **iOS (App Store):** bump `application/version` (the build number) in `export_presets.cfg`, then run `tools/release_ios.sh`. It exports the **iOS Store** preset, archives the app, and uploads it to App Store Connect.
- **Android:**
  - Needs a **Gradle build**. In the editor, run *Project → Install Android Build Template* once.
  - Set up a release keystore under *Editor Settings → Export → Android*.
  - Then export the **Android** preset (APK, test ads) or the **Android Store** preset (AAB, real ads).
  - Requirements: minSdk 24, targetSdk 36, and **Java 21** (Gradle fails on Java 25: "Unsupported class file major version 69").
  - Store build command:
    ```sh
    K=~/Projects/JellyPebble-android-keys
    GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$K/jellypebble-upload.jks \
    GODOT_ANDROID_KEYSTORE_RELEASE_USER=jellypebble \
    GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=<storePassword from $K/keystore.properties> \
    godot --headless --install-android-build-template --export-release "Android Store" export/android_store/JellyPebble.aab
    ```
  - The upload keystore lives **outside the repo** in `~/Projects/JellyPebble-android-keys/`. Back it up: losing it means asking Google for an upload-key reset.
  - The Android build is **not yet verified on a device**.

## Verified so far

On an iPhone XS (iOS 18.7), development build:
- the SDK initialized;
- the test rewarded ad **loaded** (`success to load RewardedAd` in the device log);
- Info.plist contains the App ID, 50 SKAdNetwork IDs and `ITSAppUsesNonExemptEncryption=false`. There is no ATT text since build 9, because the app does no tracking.

### Fixed: crash on exit

The app crashed when iOS terminated it (`recursive_mutex lock failed` in `GDScript::UpdatableFuncPtr` destructor). The cause was GDScript lambdas kept in the plugin's static variables. `Ads` now passes bound methods to those APIs and clears them in `_exit_tree()`. After the fix: 3 terminate/relaunch cycles, no new crash reports.

### Not yet verified

- Watching a test ad to the end on the phone (needs a manual tap).
- The UMP consent form (needs the AdMob message from step 2).
- Anything on Android.
