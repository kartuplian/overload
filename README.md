# Overload

A native iPhone workout tracker (SwiftUI, iOS 17+) built around four things:

1. **Automatic weight increases.** Each exercise has a rep range (e.g. 8–12). Hit the top of the range on every set and the app raises the working weight for next time by that exercise's increment. After that you build back up from the bottom of the range.
2. **Streaks.** It's a weekly streak: hit your weekly goal (3 workouts by default) to keep it going. The flame on the Train tab shows the current streak, your best streak and this week's progress.
3. **Design.** Dark theme with an orange-to-pink gradient, big numbers and haptics.
4. **Rest timer.** It starts on its own when you tick off a set. You can add or remove 15 s or skip it, and a notification fires when the rest is over, even if your phone is locked.

There's also a progress chart for each exercise, a workouts-per-week chart, PR detection with estimated 1RM, history, editable routines, and JSON backup and restore. It comes with your split already set up: Back & Biceps, Chest & Triceps and Legs. All weights start at 0, so enter your real weights during the first workout. The app remembers them from then on.

## How it gets onto the iPhone (no Mac needed)

GitHub builds the app on a Mac in the cloud. AltStore then installs it with your own Apple ID.

### One-time setup

1. **GitHub:** make a free account at github.com and create a new **public** repository called `overload`, without adding a README. A public repo gets unlimited free Mac build minutes. A private one gets about 200 Mac minutes a month, which is roughly 40 builds.
2. **Upload this project:** in this folder, run:
   ```
   git remote add origin https://github.com/<your-username>/overload.git
   git push -u origin main
   ```
   That starts the build on its own. Watch it under the repo's **Actions** tab, which takes about 5–10 minutes. When it's done, `Overload.ipa` appears under **Releases → Latest build**.
3. **AltStore on the PC:** install **iTunes** and **iCloud** from Apple's website, not the Microsoft Store versions. Then install **AltServer** from altstore.io. It sits in the system tray.
4. **AltStore on the iPhone:** plug the iPhone into the PC. Click the AltServer tray icon → **Install AltStore** → pick your iPhone and sign in with your Apple ID. On the phone, go to Settings → General → VPN & Device Management and trust your Apple ID. Also turn on **Developer Mode** under Settings → Privacy & Security.
5. **Install Overload:** download `Overload.ipa` from the GitHub release onto the iPhone, for example in Safari into Files. Open AltStore → **My Apps** → **+** → pick the .ipa.

### The weekly refresh

Free Apple IDs sign apps for 7 days. AltStore refreshes them in the background whenever your iPhone and PC are on the same Wi-Fi and AltServer is running. You can also open AltStore and tap **Refresh All**. Refreshing keeps all your data. If you miss the refresh, the app just won't open until you refresh it, and your data is still there. Only **deleting** the app wipes it, so use **Settings → Export backup** now and then.

### Updating the app

Push any change to GitHub, wait for the build, download the new `.ipa` and install it through AltStore over the old one. Your data stays.
