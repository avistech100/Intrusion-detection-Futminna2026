# Use a lightweight Python base image
FROM python:3.11-slim

# Prevent Python from writing .pyc files and enable unbuffered logs
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PORT=5000

WORKDIR /app

# Install system dependencies required by OpenCV / Ultralytics (YOLO)
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgl1 \
    libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/*

# Install Python dependencies first to leverage Docker layer caching
COPY requirements.txt .
RUN pip install --no-cache-dir --upgrade pip \
    && pip install --no-cache-dir -r requirements.txt \
    && pip install --no-cache-dir gunicorn

# Copy application code and trained YOLOv8 weights
COPY server.py .
COPY model/weights/best.pt ./model/weights/best.pt

# Expose the Flask/Gunicorn port (also respects dynamic $PORT on platforms like Render)
EXPOSE 5000

# Start the Flask app with Gunicorn (1 worker + 4 threads keeps RAM usage low for PyTorch/YOLO)
CMD ["sh", "-c", "gunicorn server:app --bind 0.0.0.0:${PORT:-5000} --workers 1 --threads 4 --timeout 120"]
