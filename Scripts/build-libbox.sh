#!/bin/bash
# Build Libbox.xcframework from sing-box source
#
# Prerequisites:
#   - Go 1.23+ installed
#   - Xcode with iOS SDK
#   - gomobile: go install golang.org/x/mobile/cmd/gomobile@latest
#   - gobind: go install golang.org/x/mobile/cmd/gobind@latest

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
FRAMEWORKS_DIR="$PROJECT_DIR/Frameworks"
BUILD_DIR="/tmp/sing-box-build"

SING_BOX_VERSION="v1.12.17"
GO_MIN_VERSION="1.23"

echo "=== Building Libbox.xcframework ==="
echo "sing-box version: $SING_BOX_VERSION"

# Check Go
if ! command -v go &> /dev/null; then
    echo "Error: Go is not installed. Install Go $GO_MIN_VERSION+ from https://go.dev/dl/"
    exit 1
fi

echo "Go version: $(go version)"

# Check gomobile
if ! command -v gomobile &> /dev/null; then
    echo "Installing gomobile..."
    go install golang.org/x/mobile/cmd/gomobile@latest
    go install golang.org/x/mobile/cmd/gobind@latest
fi

echo "Initializing gomobile..."
gomobile init

# Clone or update sing-box
if [ -d "$BUILD_DIR/sing-box" ]; then
    echo "Updating sing-box..."
    cd "$BUILD_DIR/sing-box"
    git fetch --tags
    git checkout "$SING_BOX_VERSION"
else
    echo "Cloning sing-box..."
    mkdir -p "$BUILD_DIR"
    cd "$BUILD_DIR"
    git clone https://github.com/SagerNet/sing-box.git
    cd sing-box
    git checkout "$SING_BOX_VERSION"
fi

# Build tags
BUILD_TAGS="with_quic,with_wireguard,with_utls,with_reality_server,with_clash_api,with_gvisor"

echo "Building xcframework with tags: $BUILD_TAGS"

# Build the xcframework
gomobile bind -v \
    -target ios \
    -tags "$BUILD_TAGS" \
    -trimpath \
    -ldflags="-s -w" \
    -o "$FRAMEWORKS_DIR/Libbox.xcframework" \
    github.com/sagernet/sing-box/experimental/libbox

echo ""
echo "=== Build complete ==="
echo "Framework location: $FRAMEWORKS_DIR/Libbox.xcframework"
echo ""
echo "Next steps:"
echo "1. Add Libbox.xcframework to your Xcode project"
echo "2. Ensure it's embedded in both the main app and the PacketTunnel extension"
