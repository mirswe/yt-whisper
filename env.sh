#!/usr/bin/env bash

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  echo "Run this with: source ./env.sh"
  exit 1
fi

cd "$SCRIPT_DIR" || return 1
source "$SCRIPT_DIR/.venv/bin/activate"

ytspanish() {
  if [[ $# -lt 1 ]]; then
    echo 'Usage: ytspanish "YOUTUBE_URL"'
    return 1
  fi

  python -m yt_whisper.cli "$1" --format srt --model medium --task transcribe --language es
}

echo "Virtualenv active in $SCRIPT_DIR"
echo 'Run: python -m yt_whisper.cli "YOUTUBE_URL" --format srt --model medium --task transcribe'
echo 'Shortcut available in this shell: ytspanish "YOUTUBE_URL"'
