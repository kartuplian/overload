# Overload

A minimal, black-and-white iPhone workout tracker (SwiftUI, iOS 17+), built for training 6 days a week.

- **Automatic weight increases.** Each exercise has a rep range, e.g. 8–12. Hit the top of the range on every set and the working weight goes up by the exercise's increment next time. After that you build back up from the bottom of the range.
- **Day streak.** The flame at the top right counts consecutive days. At 6 training days a week you get 1 rest day per week that doesn't break it, and a second rest day in the same week does. Tap the flame for your best streak, rest days left, and an 18-week heatmap.
- **Rest timer.** It starts when you tick off a set and shows as a big countdown at the top of the workout screen. You get −15 s / Skip / +15 s, and a notification when the rest is over, even if your phone is locked.
- **Design.** Black and white with a glossy black "Today" card, a week strip, numbered routines and big numbers. It follows your phone's light or dark mode, and you can change that in Settings.
- **Extras.** It suggests the next routine in your rotation, shows "last time" reps to beat, and spots PRs (estimated 1RM). The Progress tab has an overview and per-exercise charts (1RM, weight, volume, reps over 1M–1Y). Routines are editable, and you can back up and restore your data.

It comes with your split already set up: Back & Biceps, Chest & Triceps and Legs, rotating twice a week. All weights start empty. Enter your real weights in the first workout and the app takes it from there.

## How it gets onto the iPhone (no Mac needed)

Every push to `main` builds the app on a Mac in GitHub's cloud (see the **Actions** tab). The finished app is always at this link:

**https://github.com/kartuplian/overload/releases/latest/download/Overload.ipa**

### One-time setup

1. **AltServer on the PC:** install **iTunes** and **iCloud** from Apple's website, not the Microsoft Store versions. Then install **AltServer** from altstore.io. It runs in the system tray.
2. **AltStore on the iPhone:** connect the iPhone to the PC with a cable. Click the AltServer tray icon → **Install AltStore** → pick your iPhone and sign in with your Apple ID. On the phone:
   - Settings → General → VPN & Device Management → trust your Apple ID.
   - Settings → Privacy & Security → turn on **Developer Mode** and restart.
3. **Install Overload:** open the link above in Safari on the iPhone and download the file. Then in AltStore go to **My Apps** → **+** and pick `Overload.ipa`.

### The weekly refresh

Free Apple IDs sign apps for 7 days. AltStore refreshes them in the background whenever the iPhone and PC are on the same Wi-Fi and AltServer is running, or you can tap **Refresh All** in AltStore. Refreshing keeps all your data. If a refresh is missed, the app just won't open until you refresh it. Only **deleting** the app wipes your data, so export a backup in Settings now and then.

### Updating

Push a change to GitHub, wait for the build, download the new `.ipa`, and install it over the old one in AltStore. Your data stays.
