# Installing VoiceCal on Your iPhone (No Mac Required)

`VoiceCal` is a native **SwiftUI (iOS 17+)** app using **XcodeGen**
(`project.yml`) and **GitHub Actions (`macos-latest`)**. You do **not** need a
Mac to compile it or install it on your iPhone.

---

## Step 1: Build `VoiceCal.ipa` on GitHub's Cloud Mac

1. Create a new repository on [GitHub](https://github.com/new) (e.g., `VoiceCal`).
2. Push this folder (`VoiceCal/`) to the `main` branch:
   ```bash
   git init
   git add .
   git commit -m "Initial VoiceCal iOS app"
   git branch -M main
   git remote add origin https://github.com/<YOUR_USERNAME>/VoiceCal.git
   git push -u origin main
   ```
3. On GitHub, open the **Actions** tab → click **iOS Cloud Build** (it starts
   automatically on push, or click **Run workflow**).
4. Wait ~3–8 minutes for the `macos-latest` runner to:
   - Install **XcodeGen** and generate `VoiceCal.xcodeproj`
   - Compile & run **`VoiceCalTests`** on an iPhone Simulator
   - Build the Release app and package **`VoiceCal.ipa`**
5. Scroll down to **Artifacts** and download **`VoiceCal-unsigned-ipa`**, then
   unzip it to get **`VoiceCal.ipa`**.

---

## Step 2: Install `VoiceCal.ipa` on iPhone (Free Apple ID)

Pick **one** of these tools (no jailbreak needed):

### Option A: Sideloadly (Windows — easiest first install)
1. Install **iTunes** and **iCloud** (Apple's standalone Windows installers,
   recommended over the Microsoft Store versions) and **Sideloadly**.
2. Connect your iPhone via USB cable and tap **Trust** on the iPhone.
3. Drag **`VoiceCal.ipa`** into Sideloadly, enter your Apple ID, and click
   **Start**.
4. On your iPhone:
   - **Settings → General → VPN & Device Management** → tap your Apple ID →
     **Trust**.
   - **Settings → Privacy & Security → Developer Mode** → toggle **On**
     (restart iPhone if prompted).

### Option B: AltStore / SideStore (Auto-refresh every 7 days)
1. Set up **AltStore** (via AltServer on Windows) or **SideStore** (on-device
   refresh over Wi-Fi + WireGuard VPN) once.
2. Save **`VoiceCal.ipa`** to the iPhone **Files** app.
3. Open AltStore / SideStore → **My Apps → +** → pick **`VoiceCal.ipa`**.

---

## Step 3: First Launch on iPhone

1. Tap the **Settings** tab in VoiceCal (or simply tap the Microphone button)
   and grant all 4 permissions:
   - **Microphone** (voice capture)
   - **Speech Recognition** (`fa-IR` Persian & `de-DE` German)
   - **Calendar (Full Access)** (writes Gregorian `EKEvent` + alarm)
   - **Notifications** (fires local reminder alert on time)
2. Try a quick test phrase without even speaking first:
   - Persian: `فردا ساعت ۱۰ و نیم یادم بنداز برم دکتر`
   - German: `Morgen um 14 Uhr Zahnarzt Termin`
3. Verify the event appears in the built-in **Apple Calendar** app with an
   alert set.

---

## Important Apple Free Account Limits
- Apps sideloaded with a **free Apple ID** expire after **7 days** (just
  re-sign with Sideloadly, or let **AltStore / SideStore** auto-refresh).
- Free Apple IDs allow up to **3 active sideloaded apps** at once.
- With a **paid Apple Developer account (\$99/year)**, you can deploy via
  **TestFlight** with no 7-day expiration.

## Note on Persian (`fa-IR`) & German (`de-DE`) Speech Recognition
- Date/time/title parsing (`VoiceNoteParser.swift`) is **100% offline** with
  zero API keys.
- Apple's Speech framework supports both `de-DE` and `fa-IR`. On some iOS
  devices, `de-DE` runs fully on-device while `fa-IR` may require an internet
  connection to Apple's Speech service. If Dictation/Siri isn't enabled for
  Persian or German on your iPhone, add them under **Settings → General →
  Keyboard → Keyboards**.
