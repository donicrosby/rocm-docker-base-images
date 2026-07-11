# ROCm GFX1151 base images

Minimal Ubuntu 24.04 base images for AMD Strix Halo (`gfx1151`) with a pinned
ROCm 7.13 PyTorch stack and `uv` available to downstream images.

Images are published only to GitHub Container Registry.

## Supported matrix

| PyTorch | torchvision | torchaudio | Variants |
| --- | --- | --- | --- |
| 2.10.0 | 0.25.0 | 2.10.0 | `minimal`, `full` |
| 2.11.0 | 0.26.0 | 2.11.0 | `minimal`, `full` |

Every package is pinned to its ROCm 7.13 local version, such as
`torch==2.11.0+rocm7.13.0`. The images use AMD's gfx1151 release index rather
than the rolling nightly index, so a rebuild cannot silently move to ROCm 7.14
or 7.15.

PyTorch 2.12 is not included because AMD has not published a complete ROCm
7.13 torch, torchvision, and torchaudio set for that release line.

## Tags

Tags follow this format:

```text
gfx1151-ubuntu<ubuntu>-rocm<rocm>-pytorch<pytorch>-<variant>
```

Examples:

```text
ghcr.io/donicrosby/rocm-gfx1151:gfx1151-ubuntu24.04-rocm7.13.0-pytorch2.10-minimal
ghcr.io/donicrosby/rocm-gfx1151:gfx1151-ubuntu24.04-rocm7.13.0-pytorch2.11-full
```

## Run an image

```bash
docker run --rm --network=none \
  --device /dev/kfd \
  --device /dev/dri \
  ghcr.io/donicrosby/rocm-gfx1151:gfx1151-ubuntu24.04-rocm7.13.0-pytorch2.11-minimal \
  python -c 'import torch; print(torch.__version__, torch.cuda.is_available())'
```

The host needs a current AMDGPU driver and permission to access `/dev/kfd` and
`/dev/dri`. The image runs as root by default. A downstream image that switches
to a non-root user must add the numeric host GIDs that own those devices.

## Use as a base image

Both variants include `uv`.

```dockerfile
FROM ghcr.io/donicrosby/rocm-gfx1151:gfx1151-ubuntu24.04-rocm7.13.0-pytorch2.11-minimal

RUN uv pip install transformers
```

The `minimal` variant contains Python, `uv`, PyTorch, and the ROCm packages
installed by AMD's wheels. The `full` variant additionally contains
`build-essential` and CMake for Python packages with native extensions.

## Build locally

```bash
make build-minimal
make build-full
make build-minimal-2.10
make build-full-2.10
make build-matrix
```

The default is PyTorch 2.11. To use Compose, select a version file explicitly:

```bash
docker compose --env-file versions/pytorch-2.11.env build
docker compose --env-file versions/pytorch-2.11.env run --rm smoke-test
```

On hosts where Docker bridge interfaces are unavailable, pass BuildKit's host
network explicitly:

```bash
make build-matrix DOCKER_BUILD_FLAGS=--network=host
```

## Verify

```bash
make lint
make smoke-test
scripts/verify_size.sh rocm-gfx1151:minimal-local
```

On a CPU-only host, omit the GPU device mappings:

```bash
make smoke-test GPU_DEVICE_FLAGS=
```

The smoke test imports PyTorch, reports the ROCm version, verifies that an
available GPU reports `gfx1151`, and runs a matrix multiplication. It falls
back to CPU when no GPU is present so the container can also be checked on
standard GitHub-hosted runners.

## Why not `rocm/pytorch`?

The official images are general development environments and include tooling
that is unnecessary for many downstream applications. This project provides a
small gfx1151-specific base, avoids Conda, retains `uv` for fast dependency
installation, and publishes a versioned PyTorch matrix.

## Updating dependencies

`renovate.json` tracks the pinned `uv` image, GitHub Actions, and pre-commit
hooks. PyTorch matrix updates must be verified against AMD's published gfx1151
release index before merging.

## License

MIT. See [LICENSE](LICENSE).
