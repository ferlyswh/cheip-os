#!/bin/sh
set -eu
APORTS="${1:?aports directory}"
REPO="${2:?repo directory}"
PMB="${PMB:-pmbootstrap}"

sh "$REPO/devices/oppo-a37f/build/prepare-aports.sh" "$APORTS" "$REPO"
"$PMB" checksum linux-postmarketos-qcom-msm8916 device-oppo-a37f
"$PMB" build --force --arch aarch64 linux-postmarketos-qcom-msm8916
"$PMB" build --force --arch aarch64 device-oppo-a37f
