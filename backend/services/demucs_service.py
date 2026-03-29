"""
Demucs stem separation service.
Uses Meta's Demucs htdemucs model to split audio into:
  vocals, drums, bass, other → plus a no_vocals mix (karaoke track)
"""

import subprocess
from pathlib import Path
import shutil


def separate_stems(audio_path: Path, output_dir: Path) -> dict[str, Path]:
    """
    Run Demucs on the given audio file.
    Returns a dict mapping stem name -> path to the stem MP3.

    Stems produced:
      vocals       — just the singing
      no_vocals    — everything except vocals (karaoke track)
      drums        — drum track
      bass         — bass track
      other        — everything else (guitar, keys, etc.)
    """
    stems_dir = output_dir / "stems"
    stems_dir.mkdir(exist_ok=True)

    # Run Demucs htdemucs model (4-stem: vocals, drums, bass, other)
    # --mp3 outputs MP3 instead of WAV to save bandwidth
    result = subprocess.run(
        [
            "python", "-m", "demucs",
            "--two-stems", "vocals",   # fast mode: splits into vocals + no_vocals
            "--mp3",
            "--mp3-bitrate", "192",
            "-o", str(stems_dir),
            str(audio_path),
        ],
        capture_output=True,
        text=True,
        timeout=600,  # 10 minute timeout
    )

    if result.returncode != 0:
        raise RuntimeError(f"Demucs failed: {result.stderr}")

    # Demucs outputs to stems_dir/htdemucs/<filename>/vocals.mp3 etc.
    demucs_out = _find_demucs_output(stems_dir)

    stem_paths: dict[str, Path] = {}

    vocals_path = demucs_out / "vocals.mp3"
    no_vocals_path = demucs_out / "no_vocals.mp3"

    if vocals_path.exists():
        dest = output_dir / "vocals.mp3"
        shutil.copy(vocals_path, dest)
        stem_paths["vocals"] = dest

    if no_vocals_path.exists():
        dest = output_dir / "no_vocals.mp3"
        shutil.copy(no_vocals_path, dest)
        stem_paths["no_vocals"] = dest

    # Clean up raw demucs output to save disk space
    shutil.rmtree(stems_dir, ignore_errors=True)

    if not stem_paths:
        raise RuntimeError("Demucs produced no output files")

    return stem_paths


def separate_stems_full(audio_path: Path, output_dir: Path) -> dict[str, Path]:
    """
    Full 4-stem separation (vocals, drums, bass, other).
    Slower than two-stem but gives the full mixer experience.
    """
    stems_dir = output_dir / "stems"
    stems_dir.mkdir(exist_ok=True)

    result = subprocess.run(
        [
            "python", "-m", "demucs",
            "--mp3",
            "--mp3-bitrate", "192",
            "-n", "htdemucs",           # best quality model
            "-o", str(stems_dir),
            str(audio_path),
        ],
        capture_output=True,
        text=True,
        timeout=900,
    )

    if result.returncode != 0:
        raise RuntimeError(f"Demucs failed: {result.stderr}")

    demucs_out = _find_demucs_output(stems_dir)

    stem_names = ["vocals", "drums", "bass", "other"]
    stem_paths: dict[str, Path] = {}

    for name in stem_names:
        src = demucs_out / f"{name}.mp3"
        if src.exists():
            dest = output_dir / f"{name}.mp3"
            shutil.copy(src, dest)
            stem_paths[name] = dest

    # Build no_vocals mix if we have the individual stems
    if "drums" in stem_paths and "bass" in stem_paths and "other" in stem_paths:
        no_vocals = _mix_stems_ffmpeg(
            [stem_paths["drums"], stem_paths["bass"], stem_paths["other"]],
            output_dir / "no_vocals.mp3",
        )
        stem_paths["no_vocals"] = no_vocals

    shutil.rmtree(stems_dir, ignore_errors=True)
    return stem_paths


def _find_demucs_output(stems_dir: Path) -> Path:
    """Walk stems_dir to find the directory containing stem MP3s."""
    for model_dir in stems_dir.iterdir():
        if model_dir.is_dir():
            for track_dir in model_dir.iterdir():
                if track_dir.is_dir():
                    return track_dir
    raise RuntimeError("Could not find Demucs output directory")


def _mix_stems_ffmpeg(stem_paths: list[Path], output: Path) -> Path:
    """Mix multiple stems into a single file using FFmpeg."""
    inputs = []
    for p in stem_paths:
        inputs += ["-i", str(p)]

    filter_complex = f"amix=inputs={len(stem_paths)}:duration=longest:normalize=0"

    subprocess.run(
        ["ffmpeg", "-y", *inputs, "-filter_complex", filter_complex, str(output)],
        check=True,
        capture_output=True,
        timeout=120,
    )
    return output
