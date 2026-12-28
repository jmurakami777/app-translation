# KoLens

Shows any Korean app in English on an iPhone. Double-tap the back of the phone: a translated picture of the screen appears.

Text recognition and translation run on the iPhone (Apple Vision and Translation). The app has no network code, no account and no stored screenshots.

## What it cannot do

- iOS lets no app change the text inside another app. KoLens shows a translated **picture**; close it and tap the real button.
- Some apps black out protected fields in screenshots. Those parts cannot be translated.
- Machine translation makes mistakes. An orange frame means: compare this with the Korean screen, because a number may be wrong or the text is cut off or not translated. Always check amounts and account numbers on the Korean screen.

## Requirements

iPhone with iOS 26 or later. The app is built on GitHub's Macs (`.github/workflows/build.yml`); every build is published under Releases with its test log and preview pictures.

## Install from Windows

1. Install iTunes and iCloud from apple.com (not the Microsoft Store versions), then Sideloadly from sideloadly.io.
2. Download `KoLens.ipa` from the newest release marked "success".
3. Connect the iPhone by cable, tap Trust, open Sideloadly, drop the IPA in, enter an Apple ID, press Start. A separate Apple ID used only for this is safer than your main one.
4. On the iPhone: Settings > General > VPN & Device Management > trust your Apple ID.
5. Settings > Privacy & Security > Developer Mode > on, restart.
6. **Open your Korean bank apps now.** If one refuses to run with Developer Mode on, turn the mode off again; KoLens will not run without it.
7. With a free Apple ID the app stops after 7 days. Repeat step 3 to renew; the shortcut stays.

## Set up the double tap

1. Open KoLens and download the Korean language pack.
2. Shortcuts > + > add **Take Screenshot**, **Translate Korean Screen** (KoLens), **Quick Look**. Name it "Translate".
3. Settings > Accessibility > Touch > Back Tap > Double Tap > "Translate".

If Quick Look does not suit you, use **Open Korean Screen in KoLens** in place of the last two actions.

## Without the app

This works today and never expires, but shows plain text only:
Shortcuts > + > **Take Screenshot**, **Extract Text from Image**, **Translate Text** (Korean to English), **Show Content**. Assign it to Back Tap as above.

## Code

- `Sources/Core` - pure logic: grouping lines, number check, layout, colours, glossary of app labels
- `Sources/Services` - recognition, translation, drawing
- `Sources/Intents` - the two Shortcuts actions
- `Sources/App` - screens
- `project.yml` - XcodeGen project description
