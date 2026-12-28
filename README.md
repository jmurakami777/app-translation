# KoLens

Shows any Korean app in English on an iPhone. Double-tap the back of the phone: a translated picture of the screen appears.

Text recognition and translation run on the iPhone (Apple Vision and Translation). The app has no network code, no account and no stored screenshots.

## What it cannot do

- iOS lets no app change the text inside another app. KoLens shows a translated **picture**; close it and tap the real button.
- Some apps black out protected fields in screenshots. Those parts cannot be translated.
- Plain amounts such as "1억 2,000만원" are calculated exactly, everything else is machine translation and can be wrong. An orange frame means: compare this with the Korean screen, because a number may be wrong or the text is cut off or not translated. Always check amounts and account numbers on the Korean screen.

## Requirements

iPhone with iOS 26 or later. The app is built on GitHub's Macs (`.github/workflows/build.yml`); every build is published under Releases with its test log and preview pictures.

## Install from Windows

1. If iTunes or iCloud came from the Microsoft Store, uninstall them. Install the web versions linked on [sideloadly.io](https://sideloadly.io), then install Sideloadly from the same page.
2. Download `KoLens.ipa` from the newest release marked "success".
3. Connect the iPhone by cable and tap Trust. Open Sideloadly, drop the IPA in, enter an Apple ID and press Start. A separate Apple ID used only for this is safer than your main one.
4. On the iPhone: Settings > General > VPN & Device Management > your Apple ID > Trust.
5. Settings > Privacy & Security > Developer Mode (near the bottom) > on > Restart. After the restart, unlock, tap Enable and enter the passcode. The switch may stay hidden until the app has been installed once.
6. **Open your Korean bank apps now.** If one refuses to run with Developer Mode on, turn the mode off again; KoLens will not run without it.

With a free Apple ID the app stops after 7 days. To renew it, repeat step 3 with the **same** Apple ID; the shortcut stays. Sideloadly can also renew by itself while the PC is on, the iPhone is on the same Wi-Fi (or cable) and its screen is on. A free Apple ID allows 3 such apps at a time; KoLens is one.

## Set up the double tap

1. Open KoLens and tap "Download language pack". The row must change to "Korean to English is ready". If it does not, download Korean and English in Settings > Apps > Translate > Languages.
2. Take a screenshot in a Korean app, then tap "Translate a saved screenshot" in KoLens. This tests KoLens alone.
3. Shortcuts > + > add **Take Screenshot**, **Translate Korean Screen** (KoLens), **Quick Look**. Name it "Translate". Run it once there and choose "Always Allow" when asked.
4. Settings > Accessibility > Touch > Back Tap > Double Tap > "Translate".

If Quick Look does not suit you, use **Open Korean Screen in KoLens** in place of the last two actions.

If something fails, note the step and the exact message.

## Without the app

This works today and never expires, but shows plain text only:
Shortcuts > + > **Take Screenshot**, **Extract Text from Image**, **Translate Text** (Korean to English), **Show Content**. Assign it to Back Tap as above.

## Code

- `Sources/Core` - pure logic: grouping lines, number check, layout, colours, glossary of app labels
- `Sources/Services` - recognition, translation, drawing
- `Sources/Intents` - the two Shortcuts actions
- `Sources/App` - screens
- `project.yml` - XcodeGen project description
