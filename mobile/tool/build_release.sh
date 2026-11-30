#!/usr/bin/env bash
# A release without a valid upload key is a failure, never a debug-signed APK.
set -euo pipefail
tag="${1:-}"
if [[ ! "$tag" =~ ^v([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
  echo "Release tag must be vMAJOR.MINOR.PATCH" >&2; exit 2
fi
if grep -q '\\.invalid' config/staging.json; then
  echo "Configure a reachable HTTPS staging API before release" >&2; exit 8
fi
if [[ ! -f android/key.properties || ! -f android/app/upload-keystore.jks ]]; then
  echo "Refusing unsigned/debug-signed release: upload key not configured" >&2
  exit 3
fi
if [[ -z "${EXPECTED_UPLOAD_SHA256:-}" ]]; then
  echo "EXPECTED_UPLOAD_SHA256 is required" >&2; exit 4
fi
build_number="${GITHUB_RUN_NUMBER:-1}"
version="${tag#v}"
flutter build apk --release --flavor staging \
  --build-name="$version" --build-number="$build_number" \
  --dart-define-from-file=config/staging.json \
  --obfuscate --split-debug-info="build/symbols/$version"
apk="build/app/outputs/flutter-apk/app-staging-release.apk"
if [[ ! -f "$apk" ]]; then
  echo "APK not produced" >&2; exit 5
fi
if ! command -v apksigner >/dev/null; then
  echo "apksigner is required to verify the signing certificate" >&2
  exit 6
fi
cert="$(apksigner verify --print-certs "$apk" | sed -n 's/^Signer #1 certificate SHA-256 digest: //p' | head -1)"
normalized="$(printf '%s' "$cert" | tr '[:upper:]' '[:lower:]' | tr -d ': ')"
expected="$(printf '%s' "$EXPECTED_UPLOAD_SHA256" | tr '[:upper:]' '[:lower:]' | tr -d ': ')"
if [[ -z "$normalized" || "$normalized" != "$expected" ]]; then
  echo "Release signature differs from upload key fingerprint" >&2
  exit 7
fi
echo "Verified staged release $tag (#$build_number) against upload certificate"
