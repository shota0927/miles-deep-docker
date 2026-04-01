#!/bin/bash
set -e

# miles-deep Docker ローカルビルド検証ラッパー
# Apple Silicon Mac + QEMU x86_64エミュレーション環境向け最適化

IMAGE_NAME="${1:-miles-deep}"
BUILD_LOG="build-$(date +%Y%m%d-%H%M%S).log"

# 色付き出力
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

echo_success() {
    echo -e "${GREEN}✅${NC} $1"
}

echo_warning() {
    echo -e "${YELLOW}⚠️${NC}  $1"
}

echo_error() {
    echo -e "${RED}❌${NC} $1"
}

echo ""
echo "======================================"
echo "miles-deep Docker Build Verification"
echo "======================================"
echo ""

# ビルド前チェック
echo_info "Running pre-build checks..."
echo ""

# 1. Docker起動確認
echo -n "Checking Docker daemon... "
if ! docker info >/dev/null 2>&1; then
    echo_error "Docker daemon is not running"
    echo_info "Please start Docker Desktop and try again"
    exit 1
fi
echo_success "Running"

# 2. ディスク容量確認
echo -n "Checking disk space... "
AVAILABLE_GB=$(df -BG . | awk 'NR==2 {print $4}' | sed 's/G//')
if [[ $AVAILABLE_GB -lt 10 ]]; then
    echo_warning "Low disk space: ${AVAILABLE_GB}GB available"
    echo_info "At least 10GB recommended. Continue? (y/N)"
    read -r response
    if [[ ! "$response" =~ ^[Yy]$ ]]; then
        echo_info "Build cancelled"
        exit 0
    fi
else
    echo_success "${AVAILABLE_GB}GB available"
fi

# 3. プラットフォーム検出とCPUコア数確認
echo -n "Detecting platform... "
PLATFORM=$(uname -m)
if [[ "$PLATFORM" == "arm64" ]]; then
    echo_success "Apple Silicon (ARM64)"
    echo_warning "Building for x86_64 will use QEMU emulation (slower)"

    # エミュレーション環境では並列度を制限
    NPROC=$(sysctl -n hw.ncpu)
    RECOMMENDED_PARALLELISM=$((NPROC < 4 ? NPROC : 4))
    echo_info "Detected $NPROC cores. Recommended parallelism for stable build: $RECOMMENDED_PARALLELISM"
else
    echo_success "x86_64 (native)"
    RECOMMENDED_PARALLELISM=$(nproc)
fi

echo ""
echo "======================================"
echo "Build Configuration"
echo "======================================"
echo "Image name: $IMAGE_NAME"
echo "Build log:  $BUILD_LOG"
echo "Platform:   linux/amd64 (via ${PLATFORM})"
echo "Parallelism: ${RECOMMENDED_PARALLELISM} (recommendation)"
echo ""

# ビルド開始確認
echo_info "Ready to build. This will take approximately:"
if [[ "$PLATFORM" == "arm64" ]]; then
    echo "  • 15-25 minutes on Apple Silicon (QEMU emulation)"
else
    echo "  • 5-10 minutes on x86_64 (native)"
fi
echo ""
echo_info "Start build? (y/N)"
read -r response
if [[ ! "$response" =~ ^[Yy]$ ]]; then
    echo_info "Build cancelled"
    exit 0
fi

echo ""
echo "======================================"
echo "Building Docker Image"
echo "======================================"
echo ""

# ビルド開始時刻
START_TIME=$(date +%s)

# ビルド実行（タイムスタンプ付きログ）
echo_info "Build started at $(date)"
echo_info "Logging to $BUILD_LOG"
echo ""

if docker build -t "$IMAGE_NAME:latest" . 2>&1 | tee "$BUILD_LOG"; then
    BUILD_SUCCESS=true
else
    BUILD_SUCCESS=false
fi

# ビルド終了時刻と所要時間
END_TIME=$(date +%s)
DURATION=$((END_TIME - START_TIME))
MINUTES=$((DURATION / 60))
SECONDS=$((DURATION % 60))

echo ""
echo "======================================"
echo "Build Result"
echo "======================================"
echo "Duration: ${MINUTES}m ${SECONDS}s"
echo ""

if [[ "$BUILD_SUCCESS" != "true" ]]; then
    echo_error "Build FAILED"
    echo_info "Check the log file for details: $BUILD_LOG"
    exit 1
fi

echo_success "Build completed successfully"
echo ""

# ビルド後検証
echo "======================================"
echo "Post-Build Verification"
echo "======================================"
echo ""

# 1. イメージ存在確認
echo -n "Verifying image exists... "
if docker images "$IMAGE_NAME:latest" | grep -q "$IMAGE_NAME"; then
    echo_success "OK"
else
    echo_error "Image not found"
    exit 1
fi

# 2. miles-deepバイナリ存在確認
echo -n "Verifying miles-deep binary... "
if docker run --rm "$IMAGE_NAME:latest" test -f /opt/miles-deep/miles-deep; then
    echo_success "OK"
else
    echo_error "Binary not found in image"
    exit 1
fi

# 3. バイナリ実行権限確認
echo -n "Checking binary permissions... "
if docker run --rm "$IMAGE_NAME:latest" test -x /opt/miles-deep/miles-deep; then
    echo_success "Executable"
else
    echo_error "Binary is not executable"
    exit 1
fi

# 4. バイナリサイズ確認
echo -n "Checking binary size... "
BINARY_SIZE=$(docker run --rm "$IMAGE_NAME:latest" stat -f%z /opt/miles-deep/miles-deep 2>/dev/null || \
              docker run --rm "$IMAGE_NAME:latest" stat -c%s /opt/miles-deep/miles-deep 2>/dev/null)
BINARY_SIZE_MB=$((BINARY_SIZE / 1024 / 1024))
if [[ $BINARY_SIZE_MB -gt 0 ]]; then
    echo_success "${BINARY_SIZE_MB}MB"
else
    echo_error "Binary size is 0 or cannot be determined"
    exit 1
fi

# 5. イメージサイズ確認
echo -n "Checking image size... "
IMAGE_SIZE=$(docker images "$IMAGE_NAME:latest" --format "{{.Size}}")
echo_success "$IMAGE_SIZE"

echo ""
echo "======================================"
echo "Build Summary"
echo "======================================"
echo_success "All verification checks passed!"
echo ""
echo "Image:    $IMAGE_NAME:latest"
echo "Size:     $IMAGE_SIZE"
echo "Binary:   ${BINARY_SIZE_MB}MB"
echo "Duration: ${MINUTES}m ${SECONDS}s"
echo "Log:      $BUILD_LOG"
echo ""
echo "Next steps:"
echo "  1. Test with: ./run.sh /path/to/video.mp4"
echo "  2. Or manually: docker run --rm $IMAGE_NAME:latest /opt/miles-deep/miles-deep --help"
echo ""
