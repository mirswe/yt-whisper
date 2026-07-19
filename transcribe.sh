#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ $# -lt 1 ]]; then
  echo 'Usage: ./transcribe.sh "YOUTUBE_URL"'
  exit 1
fi

source "$SCRIPT_DIR/.venv/bin/activate"
cd "$SCRIPT_DIR"

python -m yt_whisper.cli "$1" --format srt --model medium --task transcribe --language es
