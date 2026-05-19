FROM python:3.11-slim

# Aggiorna i pacchetti e installa git (insieme ad altri strumenti se presenti)
RUN apt-get update && apt-get install -y \
    git \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# 3. Installazione librerie Python necessarie per lo script di Ingestion
RUN pip install --no-cache-dir pandas pyarrow sqlalchemy psycopg2-binary

# Install uv
RUN apt-get update && apt-get install -y curl && \
    curl -LsSf https://astral.sh/uv/install.sh | sh && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# Add uv to PATH
ENV PATH="/root/.local/bin:${PATH}"

# Copy pyproject.toml first for dependency installation
COPY pyproject.toml .

# Install dependencies using uv
RUN uv pip install --system .

# Copy the rest of the project
COPY . .
