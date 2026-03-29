"""
Karaoke Maker Backend
FastAPI server that accepts YouTube URLs / audio uploads,
runs Demucs AI stem separation, and returns downloadable stems.
"""

import asyncio
import uuid
from pathlib import Path

from fastapi import BackgroundTasks, FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles

from models.schemas import JobResponse, JobStatusResponse, LyricsResponse, YoutubeRequest
from services.demucs_service import separate_stems
from services.lyrics_service import fetch_lyrics
from services.youtube_service import download_youtube_audio

app = FastAPI(title="Karaoke Maker API", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Restrict in production
    allow_methods=["*"],
    allow_headers=["*"],
)

TMP_DIR = Path("tmp")
TMP_DIR.mkdir(exist_ok=True)

# Mount tmp dir so stems can be served as static files
app.mount("/files", StaticFiles(directory=str(TMP_DIR)), name="files")

# In-memory job store (use Redis in production)
jobs: dict[str, dict] = {}


# ─── Routes ───────────────────────────────────────────────

@app.post("/youtube", response_model=JobResponse)
async def submit_youtube(request: YoutubeRequest, background_tasks: BackgroundTasks):
    """Accept a YouTube URL and kick off stem separation in the background."""
    job_id = str(uuid.uuid4())
    jobs[job_id] = {"status": "queued", "progress": 0, "error": None, "stem_urls": None}

    background_tasks.add_task(_process_youtube, job_id, request.url)
    return JobResponse(job_id=job_id)


@app.post("/upload", response_model=JobResponse)
async def upload_audio(background_tasks: BackgroundTasks, file: UploadFile = File(...)):
    """Accept an MP3/audio upload and kick off stem separation in the background."""
    allowed = {".mp3", ".wav", ".m4a", ".aac", ".flac"}
    suffix = Path(file.filename or "").suffix.lower()
    if suffix not in allowed:
        raise HTTPException(400, f"Unsupported file type: {suffix}")

    job_id = str(uuid.uuid4())
    job_dir = TMP_DIR / job_id
    job_dir.mkdir()

    audio_path = job_dir / f"original{suffix}"
    with open(audio_path, "wb") as f:
        content = await file.read()
        f.write(content)

    jobs[job_id] = {"status": "queued", "progress": 0, "error": None, "stem_urls": None}
    background_tasks.add_task(_process_audio, job_id, audio_path)
    return JobResponse(job_id=job_id)


@app.get("/job/{job_id}", response_model=JobStatusResponse)
async def get_job_status(job_id: str):
    """Poll for job status and stem download URLs when done."""
    job = jobs.get(job_id)
    if not job:
        raise HTTPException(404, "Job not found")
    return JobStatusResponse(
        job_id=job_id,
        status=job["status"],
        progress=job["progress"],
        error=job.get("error"),
        stem_urls=job.get("stem_urls"),
    )


@app.get("/lyrics", response_model=LyricsResponse)
async def get_lyrics(title: str, artist: str | None = None, duration: int | None = None):
    """Fetch synced LRC lyrics from lrclib.net."""
    lrc = await fetch_lyrics(title=title, artist=artist, duration=duration)
    return LyricsResponse(lrc=lrc)


# ─── Background tasks ─────────────────────────────────────

async def _process_youtube(job_id: str, url: str) -> None:
    job_dir = TMP_DIR / job_id
    job_dir.mkdir(exist_ok=True)

    jobs[job_id]["status"] = "processing"
    jobs[job_id]["progress"] = 5

    try:
        # Step 1: download audio from YouTube
        audio_path = await asyncio.get_event_loop().run_in_executor(
            None, download_youtube_audio, url, job_dir
        )
        jobs[job_id]["progress"] = 20

        # Step 2: run Demucs
        await _run_demucs(job_id, audio_path, job_dir)

    except Exception as exc:
        jobs[job_id]["status"] = "failed"
        jobs[job_id]["error"] = str(exc)


async def _process_audio(job_id: str, audio_path: Path) -> None:
    job_dir = audio_path.parent
    jobs[job_id]["status"] = "processing"
    jobs[job_id]["progress"] = 10

    try:
        await _run_demucs(job_id, audio_path, job_dir)
    except Exception as exc:
        jobs[job_id]["status"] = "failed"
        jobs[job_id]["error"] = str(exc)


async def _run_demucs(job_id: str, audio_path: Path, job_dir: Path) -> None:
    """Run Demucs in a thread executor (CPU-bound) and update progress."""
    jobs[job_id]["progress"] = 25

    stem_paths = await asyncio.get_event_loop().run_in_executor(
        None, separate_stems, audio_path, job_dir
    )

    jobs[job_id]["progress"] = 95

    # Build public URLs for each stem
    stem_urls: dict[str, str] = {}
    for stem_name, stem_path in stem_paths.items():
        relative = stem_path.relative_to(TMP_DIR)
        stem_urls[stem_name] = f"/files/{relative}"

    jobs[job_id]["stem_urls"] = stem_urls
    jobs[job_id]["status"] = "done"
    jobs[job_id]["progress"] = 100
