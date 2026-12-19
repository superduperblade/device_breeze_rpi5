#
# Copyright (C) 2021-2022 KonstaKANG
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/brcm/rpi5
KERNEL_PATH := device/brcm/rpi5-kernel

# Build-system-compatible host tools (no host PATH tools are allowed by Soong).
HOST_MTOOLS := $(HOST_OUT_EXECUTABLES)/mtools
HOST_MCOPY := $(HOST_OUT_EXECUTABLES)/mcopy
HOST_MMD := $(HOST_OUT_EXECUTABLES)/mmd

BOOT_FILES := $(wildcard $(DEVICE_PATH)/boot/*)
KERNEL_FILES := $(KERNEL_PATH)/Image $(wildcard $(KERNEL_PATH)/bcm2712*.dtb)
KERNEL_OVERLAY_FILES := $(wildcard $(KERNEL_PATH)/overlays/*)

$(INSTALLED_BOOTIMAGE_TARGET): $(BOOT_FILES) $(INSTALLED_RAMDISK_TARGET) $(KERNEL_FILES) $(KERNEL_OVERLAY_FILES) $(HOST_MTOOLS)
	$(call pretty,"Target boot image: $@")
	rm -f $@
	dd if=/dev/zero of=$@ bs=1M count=128
	MTOOLS=$(HOST_MTOOLS); bash -c 'exec -a mformat "$$0" -i "$$1" -F -v boot ::' "$$MTOOLS" "$@"
	$(HOST_MMD) -i $@ ::overlays
	echo $(BOARD_KERNEL_CMDLINE) > $(PRODUCT_OUT)/cmdline.txt
	$(HOST_MCOPY) -i $@ $(PRODUCT_OUT)/cmdline.txt ::
	$(HOST_MCOPY) -i $@ $(PRODUCT_OUT)/ramdisk.img ::
	for f in $(BOOT_FILES); do $(HOST_MCOPY) -i $@ $$f ::; done
	for f in $(KERNEL_FILES); do $(HOST_MCOPY) -i $@ $$f ::; done
	for f in $(KERNEL_OVERLAY_FILES); do $(HOST_MCOPY) -i $@ $$f ::overlays; done
