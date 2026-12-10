# PartySong 🎉

Personalised AI party songs, for personal use (sideloaded, not on the Play Store).
Enter details about a person, couple, group, place or occasion, pick a genre,
review AI-written lyrics, then generate a full song with vocals to play, save and share.

- **Lyrics:** Google Gemini API (`gemini-3.8-flash` by default)
- **Music:** Google Lyria 3 Pro via OpenRouter (`google/lyria-3-pro-preview:free` by default)
- Flutter (stable 3.50), Material 3, Riverpod, Dio, just_audio, share_plus, Hive CE
- Android only, min SDK 24

## API keys

Keys are passed **at build time** with `--dart-define` and are never committed.

| Key | Where to get it |
| --- | --- |
| `GEMINI_API_KEY` | https://aistudio.google.com/apikey |
| `OPENROUTER_API_KEY` | https://openrouter.ai/keys |

Copy `.env.example` to `.env` and fill in both keys. `.env` is git-ignored.

> The keys end up inside the APK, so don't share the APK publicly.

## Option A: get the APK from GitHub (no setup on your PC)

1. In the repo on GitHub: **Settings → Secrets and variables → Actions → New repository secret**.
   Add `GEMINI_API_KEY` and `OPENROUTER_API_KEY`.
2. **Actions → Build APK → Run workflow** (it also runs on every push to `main`).
3. When it finishes, open **Releases** on your phone (signed in to GitHub), download
   `PartySong.apk` and install it (allow "Install unknown apps" for your browser).

## Option B: build on Windows

Prerequisites: Flutter stable, Android Studio (for the Android SDK), and a phone with
**Developer options → USB debugging** turned on.

```powershell
flutter pub get

# Build with keys from .env
flutter build apk --release --dart-define-from-file=.env

# …or pass keys directly
flutter build apk --release --dart-define=GEMINI_API_KEY=YOUR_KEY --dart-define=OPENROUTER_API_KEY=YOUR_KEY

# Install on your phone over USB
adb devices
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

Or use the helper script: `.\scripts\build_apk.ps1 -Install`

If `adb` isn't found, it lives in `%LOCALAPPDATA%\Android\Sdk\platform-tools`.

## Check the keys first: API test screen

Open the app and tap the 🐞 icon (top right of the home screen). It shows whether each key
was built in, and has **Test Gemini** and **Test Lyria** buttons that call each API once.
The Lyria test uses the 30-second clip model by default (toggle to test the Pro model).
The log shows the model, timing, response format, and the first lines of the raw
response, which is handy if OpenRouter changes its audio format.

## Project layout

```
lib/
  config/env.dart          # --dart-define keys and model ids
  data/genres.dart         # every genre: ONE entry each
  models/                  # Genre, StyleChoice, SongRequest, Song
  services/                # LyricsProvider, MusicProvider + implementations,
                           # prompt builder, history (Hive), files/share
  providers/               # Riverpod providers (swap point: service_providers.dart)
  screens/                 # home, form, genre picker, lyrics, generating, player, API test
  widgets/                 # cards, chips, neon button, lyrics view…
```

### Adding a genre

Add one `Genre(...)` entry to `lib/data/genres.dart` with `id`, `category`, `name`, `icon`,
`description`, `stylePrompt` (instruments, BPM, era, vocal style, production) and
`lyricHints`. Never use real artist, singer or band names.

### Swapping the AI provider

Implement `MusicProvider` (or `LyricsProvider`) in a new class and return it from
`lib/providers/service_providers.dart`. Nothing else changes.

### Model overrides

`--dart-define=GEMINI_MODEL=…`, `--dart-define=LYRIA_MODEL=…`, `--dart-define=LYRIA_CLIP_MODEL=…`

## Rate limits

Free tiers are limited. On HTTP 429 the app shows a clear message, waits and retries
automatically (up to 3 tries), and offers a Retry button.
