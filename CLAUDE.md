# Karaoke Maker App

## Project overview
Flutter mobile app (iOS + Android) + Python FastAPI backend.
Users import YouTube URLs or MP3 files, the backend removes vocals via Demucs AI,
and the app plays the karaoke track with synced lyrics.

## Monorepo structure
- `flutter_app/` — Flutter app (Dart)
- `backend/` — Python FastAPI server

---

## Flutter app

### Run commands
- `flutter run` — run on connected device/emulator
- `flutter test` — unit tests
- `flutter analyze` — lint (run after every change)
- `dart format .` — auto-format
- `flutter build apk` — Android release build
- `flutter build ipa` — iOS release build

### Key dependencies
- `just_audio` — audio playback
- `flutter_sound` — microphone recording
- `youtube_explode_dart` — extract YouTube audio stream URL
- `file_picker` — local MP3 import
- `dio` — HTTP client for backend API calls
- `provider` — state management
- `path_provider` — local file storage

### Architecture
- `lib/screens/` — one file per screen
- `lib/services/` — API, audio, YouTube, storage services
- `lib/models/` — Song, Stem, KaraokeSession data classes
- `lib/widgets/` — reusable UI components
- `lib/utils/` — constants, helpers

### Rules
- All backend calls go through `lib/services/api_service.dart` only
- Use `provider` for state — no setState in screens
- Audio operations only in `lib/services/audio_service.dart`
- Every service has a corresponding test in `test/`
- No hardcoded URLs — use `lib/utils/constants.dart`

---

## Python backend

### Run commands
- `uvicorn main:app --reload --port 8000` — dev server
- `pytest -x` — run tests
- `ruff check . && ruff format .` — lint + format

### Key dependencies
- `fastapi` + `uvicorn` — web framework
- `demucs` — AI stem separation (Meta)
- `yt-dlp` — YouTube audio download
- `ffmpeg-python` — audio conversion and mixing
- `aiofiles` — async file handling

### Architecture
- `main.py` — FastAPI app + routes
- `services/demucs_service.py` — stem separation logic
- `services/youtube_service.py` — yt-dlp wrapper
- `services/audio_service.py` — FFmpeg operations
- `models/` — Pydantic request/response schemas

### Rules
- All routes return typed Pydantic response models
- Long-running jobs (Demucs) use BackgroundTasks — never block the request
- Stems stored in `tmp/<job_id>/` and cleaned up after 1 hour
- IMPORTANT: Never expose raw file paths in API responses
