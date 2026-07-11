# syntax=docker/dockerfile:1.7

ARG UV_VERSION=ghcr.io/astral-sh/uv:0.11.28
ARG UBUNTU_VERSION=24.04
ARG PYTHON_VERSION=3.12
ARG ROCM_WHEEL_INDEX=https://repo.amd.com/rocm/whl/gfx1151/
ARG PYTORCH_VERSION=2.11.0+rocm7.13.0
ARG TORCHVISION_VERSION=0.26.0+rocm7.13.0
ARG TORCHAUDIO_VERSION=2.11.0+rocm7.13.0

FROM ${UV_VERSION} AS uv-bin

FROM ubuntu:${UBUNTU_VERSION} AS builder

ARG PYTHON_VERSION
ARG ROCM_WHEEL_INDEX
ARG PYTORCH_VERSION
ARG TORCHVISION_VERSION
ARG TORCHAUDIO_VERSION

ENV UV_COMPILE_BYTECODE=1 \
    UV_LINK_MODE=copy \
    UV_PYTHON_INSTALL_DIR=/opt/uv-python \
    UV_PYTHON_PREFERENCE=only-managed \
    VIRTUAL_ENV=/opt/venv

COPY --from=uv-bin /uv /usr/local/bin/uv
COPY --from=uv-bin /uvx /usr/local/bin/uvx

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates libatomic1 libgomp1; \
    rm -rf /var/lib/apt/lists/*

RUN set -eux; \
    uv python install "${PYTHON_VERSION}"; \
    uv venv /opt/venv && \
    uv pip install --index-url "${ROCM_WHEEL_INDEX}" \
        "torch==${PYTORCH_VERSION}" \
        "torchvision==${TORCHVISION_VERSION}" \
        "torchaudio==${TORCHAUDIO_VERSION}"; \
    uv --version

FROM ubuntu:${UBUNTU_VERSION} AS runtime

ENV VIRTUAL_ENV=/opt/venv \
    PATH=/opt/venv/bin:$PATH \
    TORCH_ROCM_AOTRITON_ENABLE_EXPERIMENTAL=1 \
    PYTORCH_ALLOC_CONF=expandable_segments:True

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates libatomic1 libgomp1; \
    rm -rf /var/lib/apt/lists/*

COPY --from=builder /opt/venv /opt/venv
COPY --from=builder /opt/uv-python /opt/uv-python
COPY --from=builder /usr/local/bin/uv /usr/local/bin/uv
COPY --from=builder /usr/local/bin/uvx /usr/local/bin/uvx

CMD ["python", "-c", "import torch; print(torch.__version__)"]

FROM runtime AS minimal

FROM runtime AS full

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends build-essential cmake; \
    rm -rf /var/lib/apt/lists/*
