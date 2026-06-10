#!/bin/bash
set -e

APP_NAME="UBrowse"
VERSION="1.3"
DMG_NAME="${APP_NAME}-${VERSION}.dmg"
SCHEME="UBrowse"
BUILD_DIR="$(pwd)/.build"

XCODE_PATH=$(mdfind "kMDItemCFBundleIdentifier == 'com.apple.dt.Xcode'" 2>/dev/null | head -1)

if [ -z "${XCODE_PATH}" ]; then
    echo "ERROR: Xcode not found. Make sure Xcode is installed/in the right location (~/Applications)."
    exit 1
fi

XCODE_DEV="${XCODE_PATH}/Contents/Developer"
CURRENT_DEV=$(xcode-select -p 2>/dev/null)

if [ "${CURRENT_DEV}" != "${XCODE_DEV}" ]; then
    echo "==> Setting xcode-select to: ${XCODE_DEV}"
    sudo xcode-select -s "${XCODE_DEV}"
fi

echo "==> Cleaning previous build..."
rm -rf "${BUILD_DIR}"

echo "==> Building ${APP_NAME} (Release)..."
xcodebuild \
    -project UBrowse.xcodeproj \
    -scheme "${SCHEME}" \
    -configuration Release \
    -derivedDataPath "${BUILD_DIR}" \
    clean build

APP_PATH="${BUILD_DIR}/Build/Products/Release/${APP_NAME}.app"

if [ ! -d "${APP_PATH}" ]; then
    echo "ERROR: .app not found at ${APP_PATH}"
    exit 1
fi

echo "==> Staging DMG contents..."
STAGING=$(mktemp -d)
cp -r "${APP_PATH}" "${STAGING}/"
ln -s /Applications "${STAGING}/Applications"

echo "==> Creating ${DMG_NAME}..."
rm -f "${DMG_NAME}"
hdiutil create \
    -volname "${APP_NAME}" \
    -srcfolder "${STAGING}" \
    -ov \
    -format UDZO \
    -fs HFS+ \
    "${DMG_NAME}"

rm -rf "${STAGING}"

echo "==> Done: ${DMG_NAME}"
