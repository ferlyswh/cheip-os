#!/bin/sh
set -eu
APORTS="$1"
REPO="$2"
DEVDIR="$REPO/devices/oppo-a37f"

rm -rf "$APORTS/device/testing/linux-postmarketos-qcom-msm8916"
mkdir -p "$APORTS/device/testing/linux-postmarketos-qcom-msm8916"
cp -r "$DEVDIR/kernel/." "$APORTS/device/testing/linux-postmarketos-qcom-msm8916/"

rm -rf "$APORTS/device/testing/device-oppo-a37f"
cp -r "$DEVDIR/device-oppo-a37f" "$APORTS/device/testing/"
