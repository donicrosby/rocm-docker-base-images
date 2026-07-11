#!/usr/bin/env bash
set -euo pipefail

IMAGE=${1:-"rocm-gfx1151:minimal-local"}

echo "=== Image Size Report for $IMAGE ==="

SIZE_BYTES=$(docker image inspect "$IMAGE" --format='{{.Size}}')
SIZE_MIB=$((SIZE_BYTES / 1024 / 1024))
echo "Docker-reported size: ${SIZE_MIB} MiB"

echo ""
echo "=== Layer Breakdown ==="
docker history "$IMAGE" --format "{{.Size}}\t{{.CreatedBy}}"

echo ""
echo "=== Total ==="
echo "Docker-reported size: ${SIZE_MIB} MiB"
