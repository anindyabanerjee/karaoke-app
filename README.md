# Karaoke Maker

A cross-platform Flutter app (Android + iOS) that imports YouTube videos or MP3
files and creates karaoke tracks using AI-powered vocal removal (Demucs by Meta).

---

## Architecture

```
karaoke_app/
├── flutter_app/        # Flutter mobile app (iOS + Android)
│   ├── lib/
│   │   ├── main.dart
│   │   ├── screens/    # HomeScreen, ImportScreen, PlayerScreen
│   │   ├── services/   # ApiService, AudioService
│   │   ├── models/     # Song, JobStatus
│   │   ├── widgets/    # SongCard, StemMixer, WaveformProgress
│   │   └── utils/      # Constants, Theme
│   └── test/
├── backend/            # Python FastAPI server
│   ├── main.py         # Routes
│   ├── services/       # DemucsService, YoutubeService, LyricsService
│   ├── models/         # Pydantic schemas
│   └── tests/
├── CLAUDE.md           # Context file for Claude Code
└── docker-compose.yml
```

---

## Quick start

### 1. Start the backend

**With Docker (recommended):**
```bash
docker-compose up --build
```

**Without Docker:**
```bash
cd backend
pip install -r requirements.txt
# Also install FFmpeg: brew install ffmpeg  OR  apt install ffmpeg
uvicorn main:app --reload --port 8000
```

Backend runs at `http://localhost:8000`
API docs at `http://localhost:8000/docs`

### 2. Configure the Flutter app

Edit `flutter_app/lib/utils/constants.dart`:
```dart
// Android emulator
static const String baseUrl = 'http://10.0.2.2:8000';

// iOS simulator
static const String baseUrl = 'http://localhost:8000';

// Physical device (use your machine's LAN IP)
static const String baseUrl = 'http://192.168.1.X:8000';

// Production
static const String baseUrl = 'https://your-server.com';
```

### 3. Run the Flutter app

```bash
cd flutter_app
flutter pub get
flutter run                      # uses connected device/emulator
flutter run -d android           # Android
flutter run -d ios               # iOS
```

---

## Features

| Feature | Status |
|---|---|
| YouTube URL import | ✅ |
| MP3 / local file import | ✅ |
| Vocal removal (karaoke track) | ✅ |
| Instrument stem splitting | ✅ (4-stem: vocals/drums/bass/other) |
| Stem mixer (per-instrument volume) | ✅ |
| Synced lyrics | ✅ (via lrclib.net) |
| Song library with local storage | ✅ |
| Dark mode | ✅ |

---

## API reference

| Endpoint | Method | Description |
|---|---|---|
| `/youtube` | POST | Submit YouTube URL → returns `job_id` |
| `/upload` | POST | Upload MP3 file → returns `job_id` |
| `/job/{id}` | GET | Poll job status + get stem URLs when done |
| `/lyrics` | GET | Fetch LRC synced lyrics |
| `/files/{path}` | GET | Download a stem file |

---

## Deploying the backend

Any Linux server with Docker works. Recommended:
- **Railway** — `railway up` in the backend directory
- **Render** — connect the backend/ folder as a Docker service
- **DigitalOcean** — $12/mo droplet is enough for CPU-only Demucs

For faster processing, use a GPU instance (Demucs runs ~5× faster on GPU).
Uncomment the GPU section in `docker-compose.yml` when using nvidia-docker.

---

## Building for release

**Android APK:**
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

**Android App Bundle (Play Store):**
```bash
flutter build appbundle --release
```

**iOS (requires macOS + Xcode):**
```bash
flutter build ipa --release
```

---

## Running with Claude Code

This project includes a `CLAUDE.md` — open the project root in Claude Code
and it will automatically pick up all conventions:

```bash
cd karaoke_app
claude
```

Example prompts to try:
```
> Add a progress bar to the import screen showing download percentage
> Add pitch shifting for the vocal track using just_audio
> Add a history screen showing previously processed songs
> Write tests for the ImportScreen widget
> Add support for Spotify URL import
```
