#!/usr/bin/env bash
# parse_release_tag.sh
# Single release branch strategy (tracks distinguished by tags):
#   aN -> release/ic80xx_lab_<version> -> internal   -> versionCode 10000+N
#   bN -> release/ic80xx_lab_<version> -> alpha      -> versionCode 20000+N
#   rN -> release/ic80xx_lab_<version> -> production -> versionCode 30000+N

set -euo pipefail

TAG="${1:-}"
VERSION="${2:-2.0.0}"

if [[ -z "$TAG" ]]; then
  echo "Error: No tag provided" >&2
  echo "Usage: $0 <tag> [version]" >&2
  exit 1
fi

TAG="${TAG#refs/tags/}"
CHANNEL="${TAG:0:1}"
NUMBER="${TAG:1}"

if ! [[ "$NUMBER" =~ ^[0-9]+$ ]]; then
  echo "Error: Invalid tag number '$NUMBER' in tag '$TAG'" >&2
  exit 1
fi

case "$CHANNEL" in
  a)
    VERSION_CODE=$((10000 + NUMBER))
    PLAY_TRACK="internal"
    ;;
  b)
    VERSION_CODE=$((20000 + NUMBER))
    PLAY_TRACK="alpha"
    ;;
  r)
    VERSION_CODE=$((30000 + NUMBER))
    PLAY_TRACK="production"
    ;;
  *)
    echo "Error: Unknown channel prefix '$CHANNEL' in tag '$TAG'" >&2
    exit 1
    ;;
esac

echo "version_code=$VERSION_CODE"
echo "play_track=$PLAY_TRACK"
echo "channel=$CHANNEL"
echo "release_branch=release/ic80xx_lab_${VERSION}"
echo "tag=$TAG"
