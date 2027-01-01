BLOOD ?= blood
QEMU ?= qemu-system-x86_64
KERNEL ?= build/bzImage
export BLOOD_CPU := generic
export LC_ALL := C
APPS := notes calc monitor
ELFS := $(addprefix build/,$(APPS))
IMAGE := build/bloody-linux.cpio.gz
.NOTPARALLEL:
.PHONY: build/bloody-linux.img all check smoke live run kernel disk clean
all: $(IMAGE)
build:
	mkdir -p $@
build/init: $(wildcard system/*.blood) workspace.blood tools/link.sh | build
	$(BLOOD) build --emit ir bloody_linux.main -o build/init-ir
	sh tools/link.sh build/init-ir $@
build/pack: $(wildcard pack/*.blood) workspace.blood tools/link.sh | build
	$(BLOOD) build --emit ir pack.main -o build/pack-ir
	sh tools/link.sh build/pack-ir $@
$(ELFS): build/%: $(wildcard apps/*.blood) workspace.blood tools/link.sh | build
	$(BLOOD) build --emit ir apps.$*.main -o build/$*-ir
	sh tools/link.sh build/$*-ir $@
$(IMAGE): build/init build/pack $(ELFS) tree/etc/os-release Makefile
	rm -rf build/root
	mkdir -p build/root/store build/root/etc/apps
	cp tree/etc/os-release build/root/etc/
	@set -e; for app in $(APPS); do \
		id=$$(sha256sum build/$$app | cut -d' ' -f1); \
		cp build/$$app build/root/store/$$id-$$app; \
		printf '%s\n' "$$id" > build/root/etc/apps/$$app; \
	done
	build/pack build/init build/root build/bloody-linux.cpio
	gzip -n -9 -c build/bloody-linux.cpio > $@.tmp
	mv $@.tmp $@
kernel: build/bzImage
build/bzImage: tools/kernel.sh tools/kernel.config | build
	sh tools/kernel.sh
disk: build/bloody-linux.img
build/bloody-linux.img: $(IMAGE) $(KERNEL) bios/boot.S bios/load.inc bios/image.sh
	sh bios/image.sh "$(KERNEL)" $(IMAGE) $@
live: build/bloody-linux.img
	QEMU="$(QEMU)" sh tools/vm.sh live "$(KERNEL)" $(IMAGE) $<
run: $(IMAGE) $(KERNEL)
	QEMU="$(QEMU)" sh tools/vm.sh saved "$(KERNEL)" $(IMAGE) build/bloody-linux.img
check:
	$(BLOOD) test --engine native
	$(BLOOD) check
	$(BLOOD) lint
smoke: $(IMAGE) $(KERNEL)
	python3 checks/image.py "$(IMAGE)"
	python3 checks/boot.py "$(QEMU)" "$(KERNEL)" "$(IMAGE)"
clean:
	rm -rf build
