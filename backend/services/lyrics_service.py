"""
Lyrics service — fetches synced LRC lyrics from lrclib.net (free, no API key).
"""

import httpx


async def fetch_lyrics(
    title: str,
    artist: str | None = None,
    duration: int | None = None,
) -> str | None:
    """
    Fetch synced LRC lyrics for a song.
    Returns the LRC string or None if not found.
    """
    params: dict = {"track_name": title}
    if artist:
        params["artist_name"] = artist
    if duration:
        params["duration"] = duration

    async with httpx.AsyncClient(timeout=10) as client:
        try:
            response = await client.get(
                "https://lrclib.net/api/get",
                params=params,
            )
            if response.status_code == 200:
                data = response.json()
                return data.get("syncedLyrics") or data.get("plainLyrics")
        except Exception:
            pass

    return None
