"""Backend API tests."""

import pytest
from fastapi.testclient import TestClient
from unittest.mock import AsyncMock, MagicMock, patch
import sys
import os

sys.path.insert(0, os.path.dirname(os.path.dirname(__file__)))
from main import app

client = TestClient(app)


def test_root_health():
    """Backend should be reachable."""
    response = client.get("/docs")
    assert response.status_code == 200


def test_submit_youtube_invalid_url():
    response = client.post("/youtube", json={"url": "not-a-url"})
    # Should accept but fail during processing — job still created
    assert response.status_code == 200
    data = response.json()
    assert "job_id" in data


def test_submit_youtube_valid():
    response = client.post("/youtube", json={"url": "https://www.youtube.com/watch?v=dQw4w9WgXcQ"})
    assert response.status_code == 200
    data = response.json()
    assert "job_id" in data
    assert len(data["job_id"]) == 36  # UUID format


def test_job_not_found():
    response = client.get("/job/nonexistent-job-id")
    assert response.status_code == 404


def test_job_status_queued():
    # Submit a job first
    r = client.post("/youtube", json={"url": "https://youtube.com/watch?v=test"})
    job_id = r.json()["job_id"]

    # Check status immediately — should be queued or processing
    r2 = client.get(f"/job/{job_id}")
    assert r2.status_code == 200
    data = r2.json()
    assert data["status"] in ("queued", "processing", "done", "failed")
    assert 0 <= data["progress"] <= 100


def test_upload_invalid_format():
    from io import BytesIO
    response = client.post(
        "/upload",
        files={"file": ("test.exe", BytesIO(b"fake"), "application/octet-stream")},
    )
    assert response.status_code == 400


def test_upload_valid_mp3():
    from io import BytesIO
    # Minimal valid-looking request (actual processing will fail without Demucs)
    response = client.post(
        "/upload",
        files={"file": ("song.mp3", BytesIO(b"\xff\xfb\x90\x00" * 100), "audio/mpeg")},
    )
    assert response.status_code == 200
    assert "job_id" in response.json()


@pytest.mark.asyncio
async def test_lyrics_missing_title():
    response = client.get("/lyrics", params={"title": "totally unknown xyzxyz song"})
    assert response.status_code == 200
    # lrc may be None for unknown songs
    data = response.json()
    assert "lrc" in data
