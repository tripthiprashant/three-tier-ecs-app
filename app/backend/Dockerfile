# --------------------------------------------------
# Stage 1: Build Python dependencies
# --------------------------------------------------
FROM python:3.11-slim-bookworm AS builder

ENV PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /build

# Build dependencies are only needed in this stage
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        build-essential \
        pkg-config \
        default-libmysqlclient-dev && \
    rm -rf /var/lib/apt/lists/*

COPY requirements.txt .

# Build wheels to avoid installing compilers in runtime image
RUN python -m pip wheel \
    --wheel-dir=/wheels \
    --no-cache-dir \
    -r requirements.txt


# --------------------------------------------------
# Stage 2: Production runtime
# --------------------------------------------------
FROM python:3.11-slim-bookworm AS runtime

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PORT=5000

WORKDIR /app

# Install only runtime libraries required by MySQL client
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        libmariadb3 \
        ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# Create a dedicated non-root user
RUN groupadd --system --gid 10001 appuser && \
    useradd --system \
        --uid 10001 \
        --gid appuser \
        --home-dir /app \
        --shell /usr/sbin/nologin \
        appuser

# Install Python dependencies from the builder stage
COPY --from=builder /wheels /wheels
COPY requirements.txt .

RUN python -m pip install \
        --no-index \
        --find-links=/wheels \
        --no-cache-dir \
        -r requirements.txt && \
    rm -rf /wheels

# Copy application files with correct ownership
COPY --chown=10001:10001 app.py database.py ./

USER 10001:10001

EXPOSE 5000

# Container-level health check
HEALTHCHECK --interval=30s \
    --timeout=3s \
    --start-period=15s \
    --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:5000/api/health', timeout=2)" || exit 1

# Production WSGI server
CMD ["gunicorn", \
     "--bind", "0.0.0.0:5000", \
     "--worker-class", "gthread", \
     "--workers", "2", \
     "--threads", "4", \
     "--timeout", "60", \
     "--graceful-timeout", "30", \
     "--keep-alive", "5", \
     "--max-requests", "1000", \
     "--max-requests-jitter", "100", \
     "--access-logfile", "-", \
     "--error-logfile", "-", \
     "app:app"]
