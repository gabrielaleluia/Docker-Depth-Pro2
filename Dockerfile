FROM python:3.11-slim

ENV PYTHONUNBUFFERED=1 \
    HF_HOME=/models/huggingface \
    HF_HUB_CACHE=/models/huggingface/hub \
    UV_LINK_MODE=copy

RUN apt-get update && apt-get install -y --no-install-recommends \
    git ffmpeg libglib2.0-0 libgomp1 libgl1 \
    && rm -rf /var/lib/apt/lists/*

RUN pip install --no-cache-dir uv

WORKDIR /app

# Depth Pro 2 code version (Apple), pinned to a commit so every build gives the same version.
# To update, change this commit (or pass --build-arg DEPTHPRO_COMMIT=<sha>) and run docker compose build.
# Versao do codigo do Depth Pro 2 (Apple), fixada num commit: todo build gera a mesma versao.
# Para atualizar, troque o commit (ou use --build-arg DEPTHPRO_COMMIT=<sha>) e rode docker compose build.
ARG DEPTHPRO_COMMIT=aa389cbb0b74341664ed663a0966c859905cd6c0
LABEL depthpro2.commit=$DEPTHPRO_COMMIT
ENV DEPTHPRO_COMMIT=$DEPTHPRO_COMMIT

RUN git init -q . \
    && git remote add origin https://github.com/apple-aiml-research/ml-depth-pro-2.git \
    && git fetch -q --depth 1 origin "$DEPTHPRO_COMMIT" \
    && git checkout -q --detach FETCH_HEAD

# Install the project and its dependencies. The uv cache is kept between builds, so an update
# doesn't download PyTorch again. PyTorch Linux wheels include the CUDA runtime; Docker Desktop
# passes the host NVIDIA driver through to the container.
# O cache do uv fica guardado entre builds: atualizar nao baixa o PyTorch de novo.
RUN --mount=type=cache,target=/root/.cache/uv uv sync --no-dev

ENV PATH="/app/.venv/bin:$PATH"
ENTRYPOINT ["depth-pro-2"]
