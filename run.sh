#!/bin/bash
# 使い方: ./run.sh /path/to/movie.mp4
docker run --rm --platform=linux/amd64 \
  -v ~/miles-deep-docker/model:/opt/miles-deep/model \
  -v "$(dirname "$1")":/videos \
  miles-deep \
  /opt/miles-deep/miles-deep -t blowjob_handjob "/videos/$(basename "$1")"
