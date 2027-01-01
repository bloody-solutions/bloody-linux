export BLOOD ?= blood
export BLOOD_CPU := generic
export LC_ALL := C
export KERNEL ?= build/bzImage
HOST := build/host
IMAGE := build/bloody-linux.cpio.gz
DISK := build/bloody-linux.img
SOURCES := $(wildcard system/*.blood pack/*.blood apps/*.blood) workspace.blood tree/etc/os-release

.PHONY: all check test typecheck lint host-check host-test host-build kernel disk run live direct smoke verify benchmark clean
all: $(IMAGE)

$(HOST): $(wildcard host/*.blood) Makefile
	mkdir -p build
	$(MAKE) -C host -f ../Makefile host-build
host-build:
	$(BLOOD) build -o ../build/host

$(IMAGE): $(HOST) $(SOURCES)
	$(HOST) image
kernel: build/bzImage
build/bzImage: $(HOST) kernel.config
	$(HOST) kernel
disk: $(DISK)
$(DISK): $(IMAGE) $(KERNEL) FORCE
	$(HOST) disk
.PHONY: FORCE
FORCE:

check: typecheck lint test host-check verify
typecheck:
	$(BLOOD) check
lint:
	$(BLOOD) lint
test:
	$(BLOOD) test --engine native
host-check:
	$(MAKE) -C host -f ../Makefile host-test
host-test:
	$(BLOOD) check
	$(BLOOD) lint
	$(BLOOD) test --engine native

live smoke: $(DISK)
	$(HOST) $@
run direct: $(IMAGE) $(KERNEL)
	$(HOST) $@
verify: $(IMAGE)
	$(HOST) verify
benchmark: $(HOST)
	$(HOST) benchmark
clean:
	rm -rf build

# Keep the optional graphical client separate from the headless toolchain.
.PHONY: desktop desktop-live desktop-smoke desktop-check
build/desktop: $(wildcard desktop/*.blood) Makefile
	mkdir -p build
	cd desktop && $(BLOOD) build -o ../build/desktop
desktop desktop-live: $(IMAGE) $(KERNEL) build/desktop
	$(HOST) $@
desktop-check:
	cd desktop && $(BLOOD) check && $(BLOOD) lint && $(BLOOD) test --engine native
desktop-smoke: $(IMAGE) $(KERNEL) desktop-check build/desktop
	SDL_VIDEODRIVER=dummy $(HOST) $@
