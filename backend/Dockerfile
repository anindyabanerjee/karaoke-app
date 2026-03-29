FROM python:3.12-slim

# Install system dependencies: FFmpeg + build tools for Demucs
RUN apt-get update && apt-get install -y \
    ffmpeg \
    git \
    build-essential \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Install Python deps first (layer cache)
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Pre-download Demucs htdemucs model weights (~85 MB)
RUN python -c "import demucs; from demucs.pretrained import get_model; get_model('htdemucs')"

COPY . .

# Create tmp directory for job files
RUN mkdir -p tmp

EXPOSE 8000

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
