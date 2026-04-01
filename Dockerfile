FROM --platform=linux/amd64 ubuntu:20.04

ENV DEBIAN_FRONTEND=noninteractive

# 基本依存ライブラリ
RUN apt-get update && apt-get install -y \
    git build-essential cmake \
    pkg-config \
    libopencv-dev \
    libboost-all-dev \
    libprotobuf-dev protobuf-compiler \
    libgoogle-glog-dev libgflags-dev \
    libhdf5-serial-dev \
    libleveldb-dev libsnappy-dev \
    liblmdb-dev \
    libopenblas-dev \
    libatlas-base-dev \
    ffmpeg \
    wget \
    && rm -rf /var/lib/apt/lists/*

# miles-deepをクローン（Caffeサブモジュールごと）
RUN git clone --recursive https://github.com/ryanjay0/miles-deep.git /opt/miles-deep

WORKDIR /opt/miles-deep

# OpenCV 2.x から 4.x への API 移行パッチ
RUN find caffe -name "*.cpp" -o -name "*.hpp" | xargs sed -i 's/CV_LOAD_IMAGE_COLOR/cv::IMREAD_COLOR/g' && \
    find caffe -name "*.cpp" -o -name "*.hpp" | xargs sed -i 's/CV_LOAD_IMAGE_GRAYSCALE/cv::IMREAD_GRAYSCALE/g' && \
    find caffe -name "*.cpp" -o -name "*.hpp" | xargs sed -i 's/CV_LOAD_IMAGE_UNCHANGED/cv::IMREAD_UNCHANGED/g' && \
    find caffe -name "*.cpp" -o -name "*.hpp" | xargs sed -i 's/CV_IMWRITE_PNG_COMPRESSION/cv::IMWRITE_PNG_COMPRESSION/g' && \
    find caffe -name "*.cpp" -o -name "*.hpp" | xargs sed -i 's/CV_IMWRITE_JPEG_QUALITY/cv::IMWRITE_JPEG_QUALITY/g'

# CPU専用のMakefile設定を準備 + OpenCVライブラリを強制追加
RUN cp Makefile.caffe Makefile.caffe.backup && \
    sed -i 's/^# CPU_ONLY/CPU_ONLY/' Makefile.caffe && \
    # パス設定を追加（OpenCV 4のパスを含める）
    sed -i '/^INCLUDE_DIRS/d' Makefile.caffe && \
    sed -i '/^LIBRARY_DIRS/d' Makefile.caffe && \
    echo "INCLUDE_DIRS := /usr/include /usr/include/opencv4 /usr/include/hdf5/serial" >> Makefile.caffe && \
    echo "LIBRARY_DIRS := /usr/lib /usr/lib/x86_64-linux-gnu /usr/lib/x86_64-linux-gnu/hdf5/serial" >> Makefile.caffe && \
    # OpenCV 4のライブラリを明示的に追加
    echo "LIBRARIES += opencv_core opencv_highgui opencv_imgproc opencv_imgcodecs opencv_videoio" >> Makefile.caffe && \
    # Caffe Makefileに直接OpenCVリンクフラグを追加
    echo 'LDFLAGS += -lopencv_core -lopencv_highgui -lopencv_imgproc -lopencv_imgcodecs -lopencv_videoio' >> Makefile.caffe

# ビルド実行（Pythonバインディングをスキップ）並列ビルドで高速化
RUN cp Makefile.caffe caffe/Makefile.config && \
    make -j$(nproc) -C caffe all CPU_ONLY=1 && \
    # distributeの代わりに必要なファイルを手動でコピー
    mkdir -p caffe/distribute/lib && \
    mkdir -p caffe/distribute/bin && \
    mkdir -p caffe/distribute/include && \
    cp -r caffe/.build_release/lib/* caffe/distribute/lib/ && \
    cp -r caffe/.build_release/tools/* caffe/distribute/bin/ && \
    cp -r caffe/include/* caffe/distribute/include/ && \
    # miles-deepのメインバイナリをビルド
    make -j$(nproc) miles-deep

WORKDIR /videos
