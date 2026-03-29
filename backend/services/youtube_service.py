"""
YouTube audio download service using yt-dlp.
Downloads the best available audio stream as MP3.
"""

from pathlib import Path
import yt_dlp


def download_youtube_audio(url: str, output_dir: Path) -> Path:
    """
    Download audio from a YouTube URL to output_dir.
    Returns the path to the downloaded MP3 file.
    """
    output_template = str(output_dir / "original.%(ext)s")

    ydl_opts = {
        "format": "bestaudio/best",
        "postprocessors": [
            {
                "key": "FFmpegExtractAudio",
                "preferredcodec": "mp3",
                "preferredquality": "192",
            }
        ],
        "outtmpl": output_template,
        "quiet": True,
        "no_warnings": True,
        # Prevent age-gate and geo-restriction issues
        "cookiefile": None,
        "extractor_args": {"youtube": {"skip": ["hls", "dash"]}},
    }

    with yt_dlp.YoutubeDL(ydl_opts) as ydl:
        info = ydl.extract_info(url, download=True)
        title = info.get("title", "Unknown")
        _ = title  # available if needed for metadata

    mp3_path = output_dir / "original.mp3"
    if not mp3_path.exists():
        raise RuntimeError("yt-dlp download succeeded but MP3 file not found")

    return mp3_path


def get_youtube_metadata(url: str) -> dict:
    """
    Fetch YouTube video metadata without downloading.
    Returns title, artist (uploader), duration, thumbnail_url.
    """
    ydl_opts = {
        "quiet": True,
        "no_warnings": True,
        "skip_download": True,
    }

    with yt_dlp.YoutubeDL(ydl_opts) as ydl:
        info = ydl.extract_info(url, download=False)

    return {
        "title": info.get("title", "Unknown"),
        "artist": info.get("uploader") or info.get("channel"),
        "duration_seconds": info.get("duration", 0),
        "thumbnail_url": info.get("thumbnail"),
    }
