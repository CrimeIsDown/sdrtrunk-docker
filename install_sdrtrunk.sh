#!/bin/bash
set -euo pipefail

platform="$1"
nightly_sha256="$2"
jmbe_version=3.1.0

case "$platform" in
    linux/amd64)
        architecture=x86_64
        jmbe_sha256=be2300807508b2bca992e7b2b265f3cb379c1f322b49608107d01c866070af08
        ;;
    linux/arm64)
        architecture=aarch64
        jmbe_sha256=e124fde32438899d4f5201ad10eed4f96615b587b8f600b4dedbee211fbbfea1
        ;;
    *)
        echo "Unsupported platform: $platform" >&2
        exit 1
        ;;
esac

work_dir="$(mktemp -d)"
trap 'rm -rf "$work_dir"' EXIT
cd "$work_dir"

nightly="sdr-trunk-linux-${architecture}-vnightly"
archive="${nightly}.zip"
if [[ -n "$nightly_sha256" && -f "/mnt/sdrtrunk-artifacts/$archive" ]]; then
    ln -s "/mnt/sdrtrunk-artifacts/$archive" "$archive"
else
    curl -fsSL --retry 3 -o "$archive" "https://github.com/DSheirer/sdrtrunk/releases/download/nightly/$archive"
fi

if [[ -n "$nightly_sha256" ]] && ! printf '%s  %s\n' "$nightly_sha256" "$archive" | sha256sum --check --status; then
    echo "The SDRTrunk nightly archive does not match the pinned build. Place the verified archive in artifacts/." >&2
    exit 1
fi
unzip -q "$archive"
mv "$nightly" /opt/sdrtrunk

creator="creator-linux-${architecture}-v${jmbe_version}"
creator_archive="jmbe-${creator}.zip"
curl -fsSL --retry 3 -o "$creator_archive" \
    "https://github.com/DSheirer/jmbe/releases/download/v${jmbe_version}/$creator_archive"
printf '%s  %s\n' "$jmbe_sha256" "$creator_archive" | sha256sum --check
unzip -q "$creator_archive"
install -d /opt/sdrtrunk/jmbe
codec="/opt/sdrtrunk/jmbe/jmbe-${jmbe_version}.jar"
"./$creator/bin/creator" "$codec"
unzip -Z1 "$codec" | grep -Fx 'jmbe/JMBEAudioLibraryV3.class'
