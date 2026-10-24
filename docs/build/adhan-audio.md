# Adhan recording

The app ships no recording, so an adhan alert plays the phone's alarm sound until one is added.
The phone also lets you pick any sound file per prayer (Alerts, then the prayer, then "Choose a sound file").

## Adding a bundled recording

Use a recording you are licensed to distribute (your own, public domain, CC0 or CC BY with credit in the
About screen). Do not use another app's audio. Then:

```bash
cd app
tool/make_adhan.sh ~/Downloads/adhan.mp3 0 14.5   # takbeer runs from 0 s to 14.5 s of the recording
```

That writes `android/app/src/main/res/raw/adhan_full.ogg` and `adhan_takbeer.ogg` (mono Opus in Ogg, small).
Rebuild; nothing else changes. In Alerts, each prayer's sound screen has an Adhan group:

- **Full adhan**: plays `adhan_full`.
- **Takbeer only**: plays `adhan_takbeer`.

A file picked with "Choose a sound file" wins over both. A recording plays once and ends the alert; only
the phone's own alarm sound loops (for at most 30 seconds). If one file is missing, that choice falls back to
the phone's alarm sound.

## Finding the takbeer time

Open the recording in any player and note where the first "Allahu Akbar" phrase ends (four repeats in the
standard adhan, about 10 to 20 seconds). Pass that as the end time.
