#!/usr/bin/env python3
import os
import sys

import torch


def main() -> int:
    print(f"PyTorch version: {torch.__version__}")
    print(f"ROCm version: {torch.version.hip}")

    print("✓ torch imported successfully")

    if torch.cuda.is_available():
        properties = torch.cuda.get_device_properties(0)
        expected_arch = os.environ.get("EXPECTED_GPU_ARCH", "gfx1151")
        print(f"✓ GPU detected: {properties.name} ({properties.gcnArchName})")
        print(f"  Device count: {torch.cuda.device_count()}")

        if properties.gcnArchName != expected_arch:
            print(f"✗ Expected {expected_arch}, found {properties.gcnArchName}")
            return 2

        x = torch.randn(100, 100, device="cuda")
        y = torch.randn(100, 100, device="cuda")
        result = torch.matmul(x, y)
        print(f"✓ GPU matrix multiply passed: {result.shape}")
    else:
        print("⚠ No GPU detected (CPU-only mode)")
        x = torch.randn(10, 10)
        y = torch.randn(10, 10)
        result = torch.matmul(x, y)
        print(f"✓ CPU matrix multiply passed: {result.shape}")

    print("All checks passed!")
    return 0


if __name__ == "__main__":
    sys.exit(main())
