# Oppo A37 (`oppo-a37f`)

Oppo A37 (A37f): Snapdragon 410 (MSM8916, 4x Cortex-A53), 2 GB RAM, 16 GB eMMC, Adreno 306, 720x1280 BOE ILI9881C DSI panel, Synaptics S3203 touchscreen, LIS3DH accelerometer, BQ24196 charger, LM3630A backlight.

## Install

Cheip OS runs from the internal `userdata` partition, chainloaded by `lk2nd` in the `boot` partition. The stock `system` partition is left untouched and is mounted read-only at boot to copy the WCNSS Wi-Fi files; no vendor blobs are shipped in the image.

Back up the phone first (at least `boot`, `recovery`, `modemst1`, `modemst2`, `fsg`, `fsc`, `persist`, and the current Android `system`) off the phone. Never overwrite `recovery`, `modem`, `modemst1`, `modemst2`, `fsg`, `fsc`, `ssd`, `aboot`, `sbl1`, `rpm`, `tz`, `hyp`, `oem`, `system` or `persist`.

Steps are also in [`install.json`](install.json). Short version, from TWRP with adb root:

1. Build `lk2nd` for MSM8916: `make TOOLCHAIN_PREFIX=arm-none-eabi- LK2ND_ADTBS="msm8916-mtp.dtb" LK2ND_QCDTS= lk2nd-msm8916` in [msm8916-mainline/lk2nd](https://github.com/msm8916-mainline/lk2nd). The OPPO A37 boots lk2nd only with the appended DTB, not with a QCDT. The released board entry in lk2nd already matches `oppo,a37`.
2. In TWRP: `adb root`, then write `lk2nd.img` to `/dev/block/bootdevice/by-name/boot` and stream `oppo-a37f.img` into `/dev/block/bootdevice/by-name/userdata`:
   ```sh
   adb push lk2nd.img /tmp/lk2nd.img
   adb shell "dd if=/tmp/lk2nd.img of=/dev/block/bootdevice/by-name/boot bs=4096"
   xz -dc oppo-a37f.img.xz | adb shell "dd of=/dev/block/bootdevice/by-name/userdata bs=1048576"
   ```
3. Reboot. First start password: `147147`. The phone appears over USB at `ssh cheip@172.16.42.1` with the same password.

## What is here

- [`device.json`](device.json): device metadata and support status.
- [`install.json`](install.json): TWRP/eMMC install instructions.
- [`build.sh`](build.sh) and [`build/prepare-aports.sh`](build/prepare-aports.sh): copy the kernel and device package into pmaports and build them with pmbootstrap.
- [`kernel/`](kernel): `linux-postmarketos-qcom-msm8916` 6.12.1 config and four patches:
  - `0001`: kbuild `-fno-builtin-wcslen` fix.
  - `0002`: OPPO 15399 BOE ILI9881C 720p panel driver.
  - `0003`: `msm8916-oppo-a37.dts` (panel, backlight, touchscreen, touch keys, LIS3DH accelerometer, BQ24196 charger/battery, USB OTG/ID extcon, audio amplifier and sound card, WCNSS).
  - `0004`: wcn36xx workaround for hardware crypto and BMPS.
- [`device-oppo-a37f/`](device-oppo-a37f): postmarketOS device package (`deviceinfo`, cmdline, initramfs modules, udev/hwdb rules, NetworkManager and modprobe settings, WCNSS NV fallback symlink).
- [`pkg/`](pkg): the `cheip-device-oppo-a37f` package:
  - `shell.env`: picks Skia OpenGL, FemtoVG or software for the Cheip shell on the Adreno 306.
  - `oppoa37-audio.start` and `oppoa37-hifi.conf`: installs the proven msm8x16 UCM speaker/mic profile and selects it at boot.
  - `oppoa37-asound.conf`: 16-bit internal-card default before Cheip's Bluetooth routing.
  - `oppoa37-firmware.start`: copies `WCNSS_cfg.dat`, `WCNSS_qcom_cfg.ini` and `WCNSS_qcom_wlan_nv.bin` from the read-only stock `system` partition into `/lib/firmware/wlan/prima` at boot.
  - `cheip-device-oppo-a37f.post-install`: enables the base services and sets the boot logo/device name.

## Status

Initial port (`status: port`); hardware verification is in progress on the physical phone with Cheip OS.

- Implemented in the port: display, touch, GPU fallback, USB networking, battery and charging, audio UCM, Wi-Fi firmware extraction, sensors and modem services.
- Not yet verified on Cheip OS: display, touch, GPU, audio, Wi-Fi, Bluetooth, modem/calls/SMS, camera, GPS, suspend.
- Not supported: camera (no mainline driver for the rear/sensor stack), magnetometer MMC3416x and ALS/proximity APDS9921 (no mainline drivers).

The original MSM8916 mainline port work comes from the earlier Oppo A37 postmarketOS port by shitodcy/Azunya; lk2nd comes from the msm8916-mainline project.
