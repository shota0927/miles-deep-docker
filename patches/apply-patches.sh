#!/bin/bash
set -e

# 堅牢なパッチ適用スクリプト
# QEMU x86_64エミュレーション環境でも確実に動作するよう、
# 各パッチを個別に適用し、事前/事後条件をチェック

CAFFE_DIR="${1:-caffe}"
PATCHES_APPLIED=0
PATCHES_FAILED=0

echo "======================================"
echo "Caffe CPU_ONLY Patch Application"
echo "======================================"
echo "Target directory: $CAFFE_DIR"
echo ""

# ヘルパー関数: ファイル存在チェック
check_file_exists() {
    local file="$1"
    if [[ ! -f "$file" ]]; then
        echo "❌ Error: File not found: $file"
        return 1
    fi
    return 0
}

# ヘルパー関数: パターン存在チェック
check_pattern_exists() {
    local file="$1"
    local pattern="$2"
    if ! grep -q "$pattern" "$file" 2>/dev/null; then
        return 1
    fi
    return 0
}

# ヘルパー関数: sed適用と検証
apply_sed_patch() {
    local description="$1"
    local file="$2"
    local pattern="$3"
    local replacement="$4"

    echo -n "Applying: $description ... "

    # ファイル存在チェック
    if ! check_file_exists "$file"; then
        echo "❌ FAILED (file not found)"
        ((PATCHES_FAILED++))
        return 1
    fi

    # パターンが存在するかチェック
    if ! check_pattern_exists "$file" "$pattern"; then
        echo "⚠️  SKIPPED (pattern not found - may be already patched)"
        return 0
    fi

    # バックアップ作成
    cp "$file" "${file}.backup.$$"

    # sed実行
    if sed -i "s|$pattern|$replacement|g" "$file"; then
        # 置換が成功したか確認
        if check_pattern_exists "$file" "$pattern"; then
            echo "❌ FAILED (pattern still exists after sed)"
            mv "${file}.backup.$$" "$file"
            ((PATCHES_FAILED++))
            return 1
        else
            echo "✅ OK"
            rm -f "${file}.backup.$$"
            ((PATCHES_APPLIED++))
            return 0
        fi
    else
        echo "❌ FAILED (sed command failed)"
        mv "${file}.backup.$$" "$file"
        ((PATCHES_FAILED++))
        return 1
    fi
}

# ヘルパー関数: 行削除と検証
delete_line_patch() {
    local description="$1"
    local file="$2"
    local pattern="$3"

    echo -n "Deleting: $description ... "

    # ファイル存在チェック
    if ! check_file_exists "$file"; then
        echo "❌ FAILED (file not found)"
        ((PATCHES_FAILED++))
        return 1
    fi

    # パターンが存在するかチェック
    if ! check_pattern_exists "$file" "$pattern"; then
        echo "⚠️  SKIPPED (pattern not found - may be already patched)"
        return 0
    fi

    # バックアップ作成
    cp "$file" "${file}.backup.$$"

    # sed実行（行削除）
    if sed -i "/$pattern/d" "$file"; then
        # 削除が成功したか確認
        if check_pattern_exists "$file" "$pattern"; then
            echo "❌ FAILED (pattern still exists after deletion)"
            mv "${file}.backup.$$" "$file"
            ((PATCHES_FAILED++))
            return 1
        else
            echo "✅ OK"
            rm -f "${file}.backup.$$"
            ((PATCHES_APPLIED++))
            return 0
        fi
    else
        echo "❌ FAILED (sed command failed)"
        mv "${file}.backup.$$" "$file"
        ((PATCHES_FAILED++))
        return 1
    fi
}

echo "======================================"
echo "Phase 1: OpenCV 2.x -> 4.x API Migration"
echo "======================================"
echo ""

# OpenCV APIパッチ（全.cppと.hppファイルに適用）
find "$CAFFE_DIR" -name "*.cpp" -o -name "*.hpp" | while read -r file; do
    apply_sed_patch "CV_LOAD_IMAGE_COLOR -> cv::IMREAD_COLOR in $(basename $file)" \
        "$file" "CV_LOAD_IMAGE_COLOR" "cv::IMREAD_COLOR" || true

    apply_sed_patch "CV_LOAD_IMAGE_GRAYSCALE -> cv::IMREAD_GRAYSCALE in $(basename $file)" \
        "$file" "CV_LOAD_IMAGE_GRAYSCALE" "cv::IMREAD_GRAYSCALE" || true

    apply_sed_patch "CV_LOAD_IMAGE_UNCHANGED -> cv::IMREAD_UNCHANGED in $(basename $file)" \
        "$file" "CV_LOAD_IMAGE_UNCHANGED" "cv::IMREAD_UNCHANGED" || true

    apply_sed_patch "CV_IMWRITE_PNG_COMPRESSION -> cv::IMWRITE_PNG_COMPRESSION in $(basename $file)" \
        "$file" "CV_IMWRITE_PNG_COMPRESSION" "cv::IMWRITE_PNG_COMPRESSION" || true

    apply_sed_patch "CV_IMWRITE_JPEG_QUALITY -> cv::IMWRITE_JPEG_QUALITY in $(basename $file)" \
        "$file" "CV_IMWRITE_JPEG_QUALITY" "cv::IMWRITE_JPEG_QUALITY" || true
done

echo ""
echo "======================================"
echo "Phase 2: CUDA Headers Removal (CPU_ONLY)"
echo "======================================"
echo ""

DEVICE_ALT="$CAFFE_DIR/include/caffe/util/device_alternate.hpp"

delete_line_patch "CUDA cublas_v2.h include" "$DEVICE_ALT" "#include <cublas_v2.h>"
delete_line_patch "CUDA cuda.h include" "$DEVICE_ALT" "#include <cuda.h>"
delete_line_patch "CUDA cuda_runtime.h include" "$DEVICE_ALT" "#include <cuda_runtime.h>"
delete_line_patch "CUDA curand.h include" "$DEVICE_ALT" "#include <curand.h>"
delete_line_patch "CUDA driver_types.h include" "$DEVICE_ALT" "#include <driver_types.h>"

echo ""
echo "======================================"
echo "Summary"
echo "======================================"
echo "Patches applied: $PATCHES_APPLIED"
echo "Patches failed:  $PATCHES_FAILED"
echo "Patches skipped: (shown above as ⚠️  SKIPPED)"
echo ""

if [[ $PATCHES_FAILED -gt 0 ]]; then
    echo "❌ Some patches failed. Please check the errors above."
    exit 1
else
    echo "✅ All patches applied successfully!"
    exit 0
fi
