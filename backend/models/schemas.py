from pydantic import BaseModel, HttpUrl


class YoutubeRequest(BaseModel):
    url: str  # YouTube URL


class JobResponse(BaseModel):
    job_id: str


class JobStatusResponse(BaseModel):
    job_id: str
    status: str          # queued | processing | done | failed
    progress: int        # 0-100
    error: str | None = None
    stem_urls: dict[str, str] | None = None  # stem_name -> /files/... URL


class LyricsResponse(BaseModel):
    lrc: str | None      # LRC format lyrics or None if not found
