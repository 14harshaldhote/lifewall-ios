# LifeWall

A sensor-driven lock screen for iPhone (built for a red iPhone SE 2020, works on any iPhone with iOS 17+).
The wallpaper changes by itself through the day: morning workout, top 3 reminders, night-study revision card,
sleep countdown, travel info. **Ronin mode** shows an original animated swordsman that keeps you on one task.

No paid services, no accounts, no servers. Everything runs on the phone.

## What it uses

| Hardware / app | Used for |
|---|---|
| GPS | Sunrise, sunset, golden hour, travel mode, way back to your hotel/car |
| Gyro + compass | Homing arrow, Flip-to-Focus (phone face-down = focus starts) |
| Barometer | Floors up/down to your pin, storm warning (pressure drop) |
| Battery | Low-battery card |
| Proximity sensor | Desk mode screen turns off when face-down |
| Health | Steps, workout streak |
| Reminders app | Top 3 tasks; "leaving hotel: pack check" reminders |
| Clock app | Your wake alarm (via Shortcuts) |

## Modes

| Mode | When | Shows |
|---|---|---|
| Morning | Wake → 3h20m after | Workout, top task, sunrise |
| Work | Day | Top 3 reminders, focus hours, step nudge after 4 PM |
| Night study | Study time → sleep | Revision card (changes hourly), sleep left |
| Sleep | Sleep → wake | Time left till alarm |
| Travel | >50 km from home | Hotel distance + direction + floors, golden hour, altitude, storm |
| Offline | Travel + no network | Hotel name and coordinates, emergency number |
| Low battery | <20% and not charging | Only what you need if the phone dies |
| Packing | NFC tag on your bag | Packing checklist |

## Folder structure

```
lifewall-ios/
├── LifeWall.xcodeproj/          Xcode project + shared scheme
├── Config/                      Entitlements (HealthKit), widget Info.plist
├── LifeWall/                    App target
│   ├── App/                     App entry, main screen, permissions
│   ├── Core/                    Models, Store (saved state), Mode, Snapshot
│   ├── Logic/                   Pure math: Solar, Geo, ModeRules, formatting (unit-tested)
│   ├── Sensors/                 Battery, network, barometer, Health, Reminders, GPS
│   ├── Content/                 Revision cards, Ronin lines
│   ├── Engine/                  Reads all sensors → Snapshot; pins
│   ├── Wallpaper/               Lock screen image (red theme)
│   ├── Ronin/                   Ronin artwork + animation, Ronin mode switch
│   ├── Screens/                 Desk mode, Homing, Ronin screen
│   ├── Live/                    Lock screen timer (Live Activity)
│   ├── Intents/                 Shortcuts actions
│   └── Assets.xcassets/         App icon, accent colour
├── Shared/                      Live Activity data (app + widget)
├── LifeWallWidgets/             Widget extension: lock screen timer card
└── LifeWallTests/               Unit tests (Cmd+U)
```

## Install on your iPhone (free Apple ID)

1. Open `LifeWall.xcodeproj` in Xcode 16 or newer.
2. Click the **LifeWall** project → **Signing & Capabilities**. For **both** targets
   (`LifeWall` and `LifeWallWidgetsExtension`), pick your Team (your Apple ID).
   If Xcode says the bundle ID is taken, change `com.harshaldhote.lifewall` to something unique in both targets
   (keep `.widgets` at the end of the widget one).
3. Plug in the phone, select it at the top, press **Run** (⌘R).
4. On the phone: Settings → General → VPN & Device Management → trust your developer certificate.
   Settings → Privacy & Security → Developer Mode → on (iPhone restarts).
5. Open LifeWall → **Grant permissions** → **Set Home = here**.
6. Free Apple ID apps expire after 7 days: just press Run again.

If a free team refuses HealthKit: select the `LifeWall` target → Signing & Capabilities → remove HealthKit.
Steps and streak hide; everything else works.

## Shortcuts setup (makes it automatic)

Turn on **Run Immediately** for every automation.

**Refresh Wall** shortcut:
Get Current Location → **Build Wallpaper** (Mode: Auto, Location) → **Set Wallpaper Photo** (Lock Screen, Show Preview off)

**Pin Here** shortcut:
Get Current Location → Ask for Input (name/address) → **Save Pin** (Base)

| Automation trigger | Runs |
|---|---|
| Time of day 4:45, 8:00, 12:00, 16:00, 22:30 | Refresh Wall |
| 19:30 | Toggle Alarm "Wake" → On, then Refresh Wall |
| Alarm "Wake" is stopped | Refresh Wall |
| Battery level falls below 20%; Charger connects/disconnects | Refresh Wall |
| Focus "Work" turns on / off | Log Focus (On / Off) → Refresh Wall |
| Focus "Ronin" turns on / off | Set Ronin Mode (On / Off) → Refresh Wall |
| Leave Home; Wi-Fi disconnects | Refresh Wall |
| NFC tag (sticker on your bag) | Build Wallpaper (Packing) → Set Wallpaper Photo |
| 21:30 | Get Current Location → Log City |

Handy extras:
- Settings → Accessibility → Touch → **Back Tap**: Double Tap = Refresh Wall, Triple Tap = Pin Here.
- Control Center (iOS 18): add the Shortcuts control for **Open Ronin**, **Open Homing**, **Open Desk Mode**.
- Lock screen bottom-left button: Focus. Widget row: Weather + Calendar. Above the clock: Clock (next alarm).
- Siri: "Start Ronin in LifeWall".

## Ronin mode

An original character (white outline, red scarf). Trigger it with the Ronin Focus, the toggle in the app, Siri or
Control Center. It starts a focus session and the lock screen timer card.

| Mode | Pose | Animation (Ronin screen + Desk mode) |
|---|---|---|
| Night study / sleep / low battery | Meditating | Scarf flows, body still, slow breathing |
| Work | Standing, sword raised | Scarf flutters, light runs along the blade |
| Morning | Training | Practice cuts |
| Travel / offline / packing | Walking | Legs stride, arm swings, scarf streams back |

The lock screen wallpaper itself is a still image (an iOS rule), so there the Ronin holds the pose; the timer card ticks live.

## Revision cards

Files app → On My iPhone → LifeWall → `cards.txt`. One card per line: `Question | Answer`.

## Limits

- Health data can't be read while the phone is locked; the last value is shown.
- Floors to your pin are trusted for 4 hours (weather moves pressure ~1 hPa ≈ 3 floors).
- Location reminders fire once per pin.
- Desk mode, Homing and the Ronin screen only work while the screen is on (use Guided Access for desk mode).

## Tests

⌘U in Xcode runs the logic tests (sun times, distances, floors, mode switching, focus hours, streaks, cards).
Every push also builds the app and runs the tests on a macOS runner (GitHub Actions).
