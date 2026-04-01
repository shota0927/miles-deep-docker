#!/bin/bash
# ビルド進捗を表示しながらDockerイメージをビルド

echo "🚀 miles-deep Dockerイメージのビルドを開始..."
echo "📊 進捗を表示します（完了まで15-30分）"
echo ""

# バックグラウンドでビルド開始
docker build -t miles-deep . 2>&1 | tee /tmp/miles-deep-build.log &
BUILD_PID=$!

# 進捗表示
while kill -0 $BUILD_PID 2>/dev/null; do
    if [ -f /tmp/miles-deep-build.log ]; then
        # コンパイル済みファイル数をカウント
        COMPILED=$(grep -c "CXX " /tmp/miles-deep-build.log 2>/dev/null || echo 0)
        LINKED=$(grep -c "CXX/LD " /tmp/miles-deep-build.log 2>/dev/null || echo 0)

        echo -ne "\r📦 コンパイル済み: ${COMPILED} ファイル | リンク済み: ${LINKED} | 経過時間: $(date -u -r $(( $(date +%s) - START_TIME )) +%M:%S)   "
    fi
    sleep 5
done

wait $BUILD_PID
EXIT_CODE=$?

echo ""
if [ $EXIT_CODE -eq 0 ]; then
    echo "✅ ビルド完了！"
else
    echo "❌ ビルドエラー（終了コード: $EXIT_CODE）"
fi

exit $EXIT_CODE
