class_name AdConfig
extends RefCounted
## Ad unit configuration.
##
## Google's official TEST ids are used for every build unless the export preset
## defines the custom feature tag "store" (see export_presets.cfg → "iOS Store" /
## "Android Store"). Production ids are therefore never active in development
## builds, and a store build can never accidentally serve test ads.
##
## The AdMob *App IDs* (with "~") live in Project Settings → admob/general/*/app_id
## and are written into Info.plist / AndroidManifest by the AdMob plugin.

## Rewarded only (product decision). Interstitial support is kept behind this
## flag and is OFF; nothing in the game shows interstitials while it is false.
const INTERSTITIALS_ENABLED := false

const TEST_REWARDED := {
	"Android": "ca-app-pub-3940256099942544/5224354917",
	"iOS": "ca-app-pub-3940256099942544/1712485313",
}

## Production rewarded ad unit ids (with "/").
const PROD_REWARDED := {
	"Android": "ca-app-pub-2161868508556527/6717348248",
	"iOS": "",  # TODO(store): paste the iOS rewarded ad unit id from AdMob here
}

## Free boosters a player may get from ads per day ("occasionally").
const BOOSTER_ADS_PER_DAY := 3
const DAILY_AD_BONUS_COINS := 50
## Ignore a second show request this soon after an ad closed (double taps).
const MIN_SECONDS_BETWEEN_ADS := 2.0


static func is_store_build() -> bool:
	return OS.has_feature("store")


static func rewarded_unit_id() -> String:
	var platform := OS.get_name()
	if is_store_build():
		return PROD_REWARDED.get(platform, "")
	return TEST_REWARDED.get(platform, "")
