# Oppo A37 (`oppo-a37f`)

Oppo A37 (A37f): Snapdragon 410 (MSM8916, 4x Cortex-A53), 2 GB RAM, 16 GB eMMC, Adreno 306, 720x1280 BOE ILI9881C DSI panel, Synaptics S3203 touchscreen, LIS3DH accelerometer, BQ24196 charger, LM3630A backlight, WCNSS Wi-Fi/Bluetooth, PM8916 codec, AW8155 speaker amplifier.

## Install

Cheip OS runs from the internal `userdata` partition, chainloaded by `lk2nd` in the `boot` partition. The stock `system` partition is left untouched and is mounted read-only at boot to copy the WCNSS Wi-Fi files; no vendor blobs are shipped in the image.

Back up the phone first (at least `boot`, `recovery`, `modemst1`, `modemst2`, `fsg`, `fsc`, `persist`, and the current Android `system`) off the phone. Never overwrite `recovery`, `modem`, `modemst1`, `modemst2`, `fsg`, `fsc`, `ssd`, `aboot`, `sbl1`, `rpm`, `tz`, `hyp`, `oem`, `system` or `persist`.

Steps are also in [`install.json`](install.json). Short version, from TWRP with adb root:

1. Get `lk2nd.img` for MSM8916. The tested build is lk2nd 23.1-next-3b7896fc-20260816 (`305168` bytes, MD5 `aedba54ef5e66aed8925e5aed0b7a608`). To build it: `make TOOLCHAIN_PREFIX=arm-none-eabi- LK2ND_ADTBS="msm8916-mtp.dtb" LK2ND_QCDTS= lk2nd-msm8916` in [msm8916-mainline/lk2nd](https://github.com/msm8916-mainline/lk2nd). The OPPO A37 boots lk2nd only with the appended DTB, not with a QCDT. The released board entry in lk2nd already matches `oppo,a37`.
2. In TWRP: `adb root`, then write `lk2nd.img` to `/dev/block/bootdevice/by-name/boot` and stream `oppo-a37f.img` into `/dev/block/bootdevice/by-name/userdata`:
   ```sh
   adb push lk2nd.img /tmp/lk2nd.img
   adb shell "dd if=/tmp/lk2nd.img of=/dev/block/bootdevice/by-name/boot bs=4096"
   xz -dc oppo-a37f.img.xz | adb shell "dd of=/dev/block/bootdevice/by-name/userdata bs=1048576"
   ```
   Only these two partitions are written. Read back the hashes (or boot the image) to check the write.
3. Reboot. If TWRP's `adb reboot` lands in the lk2nd fastboot screen instead of the system, run `fastboot reboot` without flashing anything. The first start takes a few minutes.
4. Log in with password `147147`. The post-install script adds a getty on `/dev/ttyGS0` (USB serial, 115200 baud; shown as COM8 on Windows in testing), so the phone is reachable even when USB networking is not configured: user `cheip`, password `147147`. SSH over USB networking (`ssh cheip@172.16.42.1`) is the normal path on Linux/macOS; it was not usable on the Windows test computer because the NCM interface had no carrier.

To go back: in TWRP restore the backed up `boot`, `recovery` and `system` images (or flash a stock/LineageOS ROM) and wipe `userdata`.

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
  - `oppoa37-audio.start` and `oppoa37-hifi.conf`: installs the msm8x16 UCM profile (Speaker, Earpiece, Headphones, PrimaryMic, HeadsetMic) and selects the card at boot.
  - `oppoa37-asound.conf`: 16-bit internal-card default before Cheip's Bluetooth routing.
  - `cheip-oppoa37-wifi` and `70-cheip-oppo-wifi.rules`: udev helper that fixes the Wi-Fi MAC and copies `WCNSS_cfg.dat`, `WCNSS_qcom_cfg.ini` and `WCNSS_qcom_wlan_nv.bin` from the read-only stock `system` partition into `/lib/firmware/wlan/prima`.
  - `oppoa37-firmware.start`: late fallback that runs the same Wi-Fi helper.
  - `cheip-device-oppo-a37f.post-install`: enables the base services, adds the ttyGS0 getty, and sets the boot logo/device name.

## Status

Initial port (`status: port`), verified on the physical phone with Cheip OS. The stock `system` partition is still intact, so Android can be restored.

Verified working:
- Display and DRM: 720x1280 panel, `/dev/dri/card0` and `/dev/dri/renderD128`, DSI-1 connected.
- Touch: Synaptics S3203 (`s3203_ver5`, event2).
- GPU: Adreno 306 (`3.0.6.0`), Cheip shell using FemtoVG OpenGL on the GPU (`linuxkms-femtovg`).
- USB: gadget serial ACM (`1d6b:0104`), ttyGS0 getty login.
- Battery and charging: BQ24196, status Full/Charging, fuel gauge present.
- Wi-Fi: WCNSS firmware works. The lk2nd 23.1-next build looks for `local-mac-address` but the device tree property is exposed as `xxxxx-mac-address`, so wlan0 starts with a zero MAC. `cheip-oppoa37-wifi` restores `02:00:04:8d:08:97` from the DT (bluetooth `02:00:04:8d:08:96`), after which `ip link set wlan0 up`, `iw dev wlan0 scan`, NetworkManager and `nmcli device wifi list` work. AP association is untested (no credentials).
- Bluetooth: `hci0` with MAC `02:00:04:8D:08:96`, BlueZ 5.88, bluetoothd and bluealsad, discovery starts; pairing is untested.
- Accelerometer: LIS3DH (`iio:device1`, about 1g) with `iio-sensor-proxy` running.
- Speaker: verified with an external PC microphone while playing a 440 Hz tone on the phone; the recorded 440 Hz tone rose 21.9-24.5 dB above the noise floor and the 880 Hz harmonic was present. The path uses the external AW8155 amplifier from HPH_L, enabled by GPIO120 with the 5 V boost on GPIO118.
- Earpiece: verified with the same external microphone; it sounds much quieter than the speaker (about 10 dB above the noise floor). The path uses RX1/RDAC2/EAR_S.

Not working or not verified:
- Internal microphone: the `Mic1` capture path (DEC1 MUX ADC1, CIC1 MUX AMIC, ADC1 Volume 8) records only noise (`mean_volume -66 dB`, 440 Hz band `-70.3 dB`) while the speaker plays a tone that is clearly audible to the external PC microphone. ADC2 and ADC3 record digital silence (`-91 dB`). Do not expect calls or recording to work until this is solved.
- Modem: ModemManager detects the modem (QUALCOMM, firmware `Q_V1_P14`, IMEI `864878037556739`, GSM/UMTS/LTE, qmi/at ports) but reports `sim-missing`; calls, SMS and mobile data are untested.
- Camera: no `/dev/video*` or `/dev/media*` nodes.
- GPS: no `/dev/gnss*` node.
- Suspend: `/sys/power/state` is empty and `/sys/power/mem_sleep` is absent.
- Video decoding: `qcom-venus` firmware `qcom/venus-1.8/venus.mbn` is missing.
- Magnetometer MMC3416x, ALS/proximity APDS9921 and fingerprint: no mainline drivers/hardware verified.

The original MSM8916 mainline port work comes from the earlier Oppo A37 postmarketOS port by shitodcy/Azunya; lk2nd comes from the msm8916-mainline project.
