#
# Copyright (C) 2016 The CyanogenMod Project
#           (C) 2017-2022 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#
# Pantech VEGA IRON 2 (EF71) on msm-4.19: board configuration.
#

DEVICE_PATH := device/pantech/ef71

# Architecture
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := cortex-a53

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a53

TARGET_BOARD_PLATFORM := msm8937
TARGET_BOARD_PLATFORM_GPU := qcom-adreno505

# Build
BUILD_BROKEN_DUP_RULES := true
# The stock mm-camera sources and the camera HAL still export headers this way
BUILD_BROKEN_USES_BUILD_COPY_HEADERS := true
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true

# Bootloader
TARGET_BOOTLOADER_BOARD_NAME := msm8937
TARGET_NO_BOOTLOADER := true

# Graphics (Mesa, external/mesa built with meson)
BOARD_MESA3D_USES_MESON_BUILD := true
BOARD_MESA3D_GALLIUM_DRIVERS := freedreno
BOARD_MESA3D_VULKAN_DRIVERS := freedreno
# HWUI renders with Vulkan (ro.hwui.use_vulkan, set by the build system)
TARGET_USES_VULKAN := true

# Kernel (mainline)
# The upstream rmnet driver (over BAM-DMUX), which rmnetctl drives over
# rtnetlink, not the old rmnet_data one
TARGET_KERNEL_HAS_UPSTREAM_RMNET := true
BOARD_KERNEL_BASE := 0x80000000
BOARD_KERNEL_CMDLINE := androidboot.hardware=qcom loop.max_part=7 printk.devkmsg=on
BOARD_KERNEL_CMDLINE += androidboot.bootdevice=7824900.mmc androidboot.boot_devices=soc@0/7824900.mmc
BOARD_KERNEL_CMDLINE += androidboot.usbconfigfs=true androidboot.usbcontroller=ci_hdrc.0
BOARD_KERNEL_CMDLINE += androidboot.init_fatal_reboot_target=recovery
# warm resets: a cold (PSCI SYSTEM_RESET) one loses the restart reason aboot
# reads from IMEM, so reboot recovery / bootloader came up as a normal boot
BOARD_KERNEL_CMDLINE += reboot=warm
# GPU microcode in /vendor/firmware, remote processor images under its
# image/ link to the modem partition
BOARD_KERNEL_CMDLINE += firmware_class.path=/vendor/firmware
# No fbdev: nothing touches the panel before the system does, so the
# command mode NT35695 keeps the bootloader logo in its own frame memory up
# to the boot animation, as on the stock kernels (no kernel log on it either)
BOARD_KERNEL_CMDLINE += drm_kms_helper.fbdev_emulation=0
# BAM-DMUX as the rmnet_bam devices netmgrd configures
BOARD_KERNEL_CMDLINE += qcom_bam_dmux.rmnet_bam=1
# No eviction of the GPU buffers to swap: under memory pressure a submit
# waited on them to be read back, the frames of Sling Shot Extreme for
# tens of seconds. As the stock kgsl, which keeps them in memory.
BOARD_KERNEL_CMDLINE += msm.enable_eviction=0
BOARD_KERNEL_IMAGE_NAME := Image.gz
# The Pantech aboot picks the DTB appended to the kernel by board id
BOARD_KERNEL_APPEND_DTBS := qcom/msm8937-pantech-ef71.dtb
BOARD_KERNEL_PAGESIZE := 2048
BOARD_MKBOOTIMG_ARGS := --kernel_offset 0x00008000 --ramdisk_offset 0x01000000 --tags_offset 0x00000100
TARGET_KERNEL_CLANG_VERSION := r584948b
# The CUDA/HIP path flags kernel.mk adds by default trip -Werror in mainline
KERNEL_CC := CC=clang
TARGET_KERNEL_SOURCE := kernel/pantech/msm8937
TARGET_KERNEL_CONFIG := \
    msm8937_defconfig \
    ef71.config

# ANT
BOARD_ANT_WIRELESS_DEVICE := "vfs-prerelease"

# Camera
BOARD_QTI_CAMERA_32BIT_ONLY := true
TARGET_SUPPORT_HAL1 := false
TARGET_TS_MAKEUP := true
# The camera stacks allocate from the msm ION heaps: Android 17 builds
# libion as a stub unless asked for the legacy implementation
$(call soong_config_set_bool,libion,legacy_impl,true)

# Display
TARGET_SCREEN_DENSITY := 480
# The vsync of the camera HAL, through lineage.frameworks.displayservice
$(call soong_config_set_bool,surfaceflinger,register_displayservice,true)
TARGET_USES_GRALLOC1 := true
TARGET_USES_GRALLOC4 := true
TARGET_USES_HWC2 := true
TARGET_USES_ION := true
TARGET_USES_QTI_MAPPER_2_0 := true
TARGET_USES_QTI_MAPPER_EXTENSIONS_1_1 := true

# FM
BOARD_HAVE_QCOM_FM := true
TARGET_QCOM_NO_FM_FIRMWARE := true

# Filesystem
TARGET_FS_CONFIG_GEN := $(DEVICE_PATH)/config.fs

# GPS
BOARD_VENDOR_QCOM_GPS_LOC_API_HARDWARE := default
LOC_HIDL_VERSION := 4.1

# GRF/VF
BOARD_SHIPPING_API_LEVEL := 30

# HIDL
DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE := \
    $(DEVICE_PATH)/framework_compatibility_matrix.xml
DEVICE_FRAMEWORK_MANIFEST_FILE := $(DEVICE_PATH)/framework_manifest.xml
DEVICE_MANIFEST_FILE := \
    $(DEVICE_PATH)/manifest.xml \
    $(DEVICE_PATH)/configs/manifest/nfc.xml \
    $(DEVICE_PATH)/configs/manifest/radio.xml
DEVICE_MATRIX_FILE := $(DEVICE_PATH)/compatibility_matrix.xml

# Init
TARGET_INIT_VENDOR_LIB := //$(DEVICE_PATH):init_pantech_ef71
TARGET_RECOVERY_DEVICE_MODULES := init_pantech_ef71

# OTA
TARGET_OTA_ASSERT_DEVICE := ef71,IM-100,IM-100S
AB_OTA_UPDATER := false

# Partitions: no vendor partition, the vendor tree lives in /system/vendor
TARGET_COPY_OUT_VENDOR := system/vendor
BOARD_FLASH_BLOCK_SIZE := 131072 # (BOARD_KERNEL_PAGESIZE * 64)
BOARD_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_CACHEIMAGE_PARTITION_SIZE := 536870912
BOARD_PERSISTIMAGE_PARTITION_SIZE := 33554432
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 67108864
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 3758096384
BOARD_USERDATAIMAGE_PARTITION_SIZE := 26367999488
# No metadata partition: init.ef71.rc mounts a tmpfs on this mount point
BOARD_ROOT_EXTRA_FOLDERS := metadata
BOARD_ROOT_EXTRA_SYMLINKS := \
    /vendor/dsp:/dsp \
    /vendor/firmware_mnt:/firmware \
    /mnt/vendor/persist:/persist
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true

# Platform
BOARD_USES_QCOM_HARDWARE := true

# Power
TARGET_POWERHAL_MODE_EXT := $(DEVICE_PATH)/power/power-mode.cpp
TARGET_USES_INTERACTION_BOOST := true

# Properties
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/system.prop
TARGET_VENDOR_PROP += $(DEVICE_PATH)/vendor.prop

# Recovery
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/rootdir/etc/fstab.qcom

# RIL
ENABLE_VENDOR_RIL_SERVICE := true

# Shims (the vendor tree lives in /system/vendor)
TARGET_LD_SHIM_LIBS := \
    /system/vendor/bin/hw/qcrild|libshim_qcrild.so:/system/vendor/bin/netmgrd|libshim_netmgrd.so

# Security patch level
VENDOR_SECURITY_PATCH := 2019-05-01

# SELinux
include device/qcom/sepolicy-legacy-um/SEPolicy.mk
# The platform allows the su domain on all builds, against the neverallows
# of the prebuilt API policies the Treble compatibility tests build
ifneq ($(TARGET_BUILD_VARIANT),user)
SELINUX_IGNORE_NEVERALLOWS := true
endif
BOARD_VENDOR_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/vendor
BOARD_VENDOR_SEPOLICY_DIRS += \
    $(DEVICE_PATH)/sepolicy/vendor/minigbm_msm \
    external/minigbm/cros_gralloc/sepolicy
SYSTEM_EXT_PUBLIC_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/public
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/private

# Treble
PRODUCT_FULL_TREBLE_OVERRIDE := true
BOARD_VNDK_VERSION := current

# Wi-Fi (wcn36xx over nl80211, no prima driver commands or firmware modes)
BOARD_HOSTAPD_DRIVER := NL80211
BOARD_WPA_SUPPLICANT_DRIVER := NL80211
# The country code of the framework, through nl80211
BOARD_WPA_SUPPLICANT_PRIVATE_LIB := lib_driver_cmd_ef71
PRODUCT_VENDOR_MOVE_ENABLED := true
WIFI_HIDL_UNIFIED_SUPPLICANT_SERVICE_RC_ENTRY := true
WPA_SUPPLICANT_VERSION := VER_0_8_X

# Inherit from the proprietary version
include vendor/pantech/ef71/BoardConfigVendor.mk
