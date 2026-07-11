.PHONY: build-minimal build-full build-matrix build-minimal-2.10 build-minimal-2.11 build-full-2.10 build-full-2.11 smoke-test lint clean

SUPPORTED_PYTORCH_MINORS := 2.10 2.11
PYTORCH_MINOR ?= 2.11
VERSION_FILE ?= versions/pytorch-$(PYTORCH_MINOR).env

include $(VERSION_FILE)
export

IMAGE_NAME ?= rocm-gfx1151
DOCKER_BUILD_FLAGS ?=
GPU_DEVICE_FLAGS ?= --device /dev/kfd --device /dev/dri
MINIMAL_TAG ?= minimal-local
FULL_TAG ?= full-local

BUILD_ARGS = \
	--build-arg UV_VERSION=$(UV_VERSION) \
	--build-arg UBUNTU_VERSION=$(UBUNTU_VERSION) \
	--build-arg ROCM_WHEEL_INDEX=$(ROCM_WHEEL_INDEX) \
	--build-arg PYTORCH_VERSION=$(PYTORCH_VERSION) \
	--build-arg TORCHVISION_VERSION=$(TORCHVISION_VERSION) \
	--build-arg TORCHAUDIO_VERSION=$(TORCHAUDIO_VERSION)

build-minimal:
	docker build $(DOCKER_BUILD_FLAGS) --target minimal $(BUILD_ARGS) -t $(IMAGE_NAME):$(MINIMAL_TAG) .

build-full:
	docker build $(DOCKER_BUILD_FLAGS) --target full $(BUILD_ARGS) -t $(IMAGE_NAME):$(FULL_TAG) .

build-matrix: build-minimal-2.10 build-minimal-2.11 build-full-2.10 build-full-2.11

build-minimal-2.10 build-minimal-2.11:
	$(MAKE) build-minimal \
		PYTORCH_MINOR=$(patsubst build-minimal-%,%,$@) \
		VERSION_FILE=versions/pytorch-$(patsubst build-minimal-%,%,$@).env \
		MINIMAL_TAG=gfx1151-ubuntu$(UBUNTU_VERSION)-rocm$(ROCM_VERSION)-pytorch$(patsubst build-minimal-%,%,$@)-minimal

build-full-2.10 build-full-2.11:
	$(MAKE) build-full \
		PYTORCH_MINOR=$(patsubst build-full-%,%,$@) \
		VERSION_FILE=versions/pytorch-$(patsubst build-full-%,%,$@).env \
		FULL_TAG=gfx1151-ubuntu$(UBUNTU_VERSION)-rocm$(ROCM_VERSION)-pytorch$(patsubst build-full-%,%,$@)-full

smoke-test:
	docker run --rm --network=none \
		$(GPU_DEVICE_FLAGS) \
		-v "$(CURDIR)/scripts:/scripts:ro" \
		$(IMAGE_NAME):$(MINIMAL_TAG) python /scripts/smoke_test.py

lint:
	uvx pre-commit run --all-files

clean:
	@for minor in $(SUPPORTED_PYTORCH_MINORS); do \
		docker image rm "$(IMAGE_NAME):gfx1151-ubuntu24.04-rocm7.13.0-pytorch$$minor-minimal" 2>/dev/null || true; \
		docker image rm "$(IMAGE_NAME):gfx1151-ubuntu24.04-rocm7.13.0-pytorch$$minor-full" 2>/dev/null || true; \
	done
	docker image rm $(IMAGE_NAME):minimal-local $(IMAGE_NAME):full-local 2>/dev/null || true
