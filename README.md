# miles-deep Docker環境セットアップ (Apple Silicon Mac対応)

[![Build Docker Image](https://github.com/shota0927/miles-deep-docker/actions/workflows/build-docker.yml/badge.svg)](https://github.com/shota0927/miles-deep-docker/actions/workflows/build-docker.yml)

Apple Silicon Mac上でmiles-deepをDockerコンテナで動かすための環境です。
x86_64エミュレーションで動作するため、処理速度は遅くなりますが実用的に使えます。

## 🚀 クイックスタート

最も速い方法はGitHub Actionsでビルドすることです（x86_64ネイティブ環境で5-10分）。

## 前提条件

- Apple Silicon Mac (M1/M2/M3など)
- Docker Desktop for Mac がインストール済み
  - https://www.docker.com/products/docker-desktop/ からダウンロード・インストール

## セットアップ手順

### 1. Dockerイメージのビルド

以下の3つの方法から選択できます：

#### 方法A: ローカルで並列ビルド（推奨・15〜30分）

```bash
# 検証付きビルド（推奨）
./build-and-verify.sh

# または直接ビルド
docker build -t miles-deep .
```

`build-and-verify.sh` スクリプトは以下を自動実行します：
- ビルド前チェック（Docker起動確認、ディスク容量確認）
- 最適な並列度の推奨
- ビルド時間計測
- ビルド後の検証（バイナリ存在、実行権限、サイズ確認）

#### 方法B: GitHub Actionsでビルド（最速・5〜10分）

1. このリポジトリをGitHubにpush
2. GitHub ActionsでWorkflowを手動実行
3. ビルドされたイメージをダウンロード:
```bash
# Artifactをダウンロード後
gunzip -c miles-deep-image.tar.gz | docker load
```

#### 方法C: 分割ビルド（エラー時の再開が容易）

各ステップを個別に実行（詳細は後述）

### 2. モデルファイルのダウンロード

1. [miles-deepのリリースページ](https://github.com/ryanjay0/miles-deep/releases)にアクセス
2. モデルファイルをダウンロード
3. ダウンロードしたモデルファイルを `model/` ディレクトリに配置

```bash
# 例: ダウンロードしたモデルファイルを配置
cp ~/Downloads/model_file.caffemodel ./model/
```

## 使用方法

### 方法1: run.shスクリプトを使う（推奨）

```bash
./run.sh /path/to/movie.mp4
```

例：
```bash
./run.sh ~/Movies/sample_video.mp4
```

### 方法2: docker runコマンドを直接実行

```bash
docker run --rm --platform=linux/amd64 \
  -v ~/miles-deep-docker/model:/opt/miles-deep/model \
  -v ~/Movies:/videos \
  miles-deep \
  /opt/miles-deep/miles-deep -t blowjob_handjob /videos/movie.mp4
```

動画フォルダのパスは実際の環境に合わせて変更してください。

## ディレクトリ構成

```
miles_deep_test/
├── Dockerfile          # Dockerイメージの定義
├── run.sh              # 実行用スクリプト
├── model/              # モデルファイル配置ディレクトリ
└── README.md           # このファイル
```

## トラブルシューティング

### Dockerイメージのビルドが失敗する

- Docker Desktopが起動しているか確認
- ディスク容量が十分にあるか確認（最低10GB以上推奨）

### モデルファイルが見つからないエラー

- `model/` ディレクトリにモデルファイルが正しく配置されているか確認
- run.shスクリプト内のパスが正しいか確認

### 処理が非常に遅い

- Apple SiliconでのRosetta 2エミュレーション実行のため、ネイティブより遅くなります
- これは仕様です。長時間の処理を覚悟してください

## 参考リンク

- [miles-deep GitHub](https://github.com/ryanjay0/miles-deep)
- [Docker Desktop for Mac](https://www.docker.com/products/docker-desktop/)
