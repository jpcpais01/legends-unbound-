## Android delivery

Whenever delivering a new Legends Unbound APK, publish it on GitHub too. Increment both Android version fields in export_presets.cfg, test, export the ARM64 APK with the established signing key, and push the matching source to main. Run tools/publish-android.sh, then verify the latest GitHub release includes LegendsUnbound.apk and the downloaded file matches the local SHA-256. Keep signing keys outside Git. If signing or publication is unavailable, report it.

## Visual direction

Draw game artwork programmatically. Do not use image generators. Keep the hero's adult proportions and the contrast between sunlit stonework and darker Gothic spaces. Regenerate any changed assets from source and run tests/rebuild-art.sh.
