#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DEST="$ROOT/game/assets/third_party/quaternius/nature_pack"
SOURCE_COMMIT="0128ca510d653bb04d6d1e4885bd8890b5050b4f"
BASE_URL="https://raw.githubusercontent.com/trebeljahr/quaternius-showcase/$SOURCE_COMMIT/public/glb/nature_pack"
mkdir -p "$DEST"
fetch_asset() {
  local name="$1"
  local expected_blob="$2"
  local target="$DEST/$name"
  if [[ -f "$target" ]] && [[ "$(git -C "$ROOT" hash-object "$target")" == "$expected_blob" ]]; then
    echo "Verified cached asset: $name"
    return
  fi
  echo "Fetching pinned CC0 nature asset: $name"
  curl --fail --location --silent --show-error --retry 3 --connect-timeout 20 "$BASE_URL/$name" -o "$target"
  local actual_blob
  actual_blob="$(git -C "$ROOT" hash-object "$target")"
  if [[ "$actual_blob" != "$expected_blob" ]]; then
    rm -f "$target"
    echo "Hash mismatch for $name: expected $expected_blob, got $actual_blob" >&2
    exit 1
  fi
}
fetch_asset "CommonTree_1.glb" "1ec431431a6b9ce4ffcefb5460426457f573eafc"
fetch_asset "CommonTree_3.glb" "866154043d0d7fd5d8ed69f2cc28567376b74ec6"
fetch_asset "BirchTree_1.glb" "f471d85eacf2d55daaf5eb2adc384f0fa6fc9401"
fetch_asset "PineTree_1.glb" "ad802951468ccc02465a2a0ee1b4a7395acc28fb"
fetch_asset "PineTree_3.glb" "99b4a0d0c2b588482fc75b6ed11bef14c3c5fbf3"
fetch_asset "Bush_1.glb" "db58091cfc310c34b4ce0339fded9dbd01991e0e"
fetch_asset "BushBerries_1.glb" "c21615b1443afefe5f4a1392ee5fc50cd8ce7a7e"
fetch_asset "Rock_1.glb" "074ed892d5f0919cbf06f46883728550bd0cc9ad"
fetch_asset "Rock_4.glb" "9537df68f7042a6cec20e6ebb57a171c7c9a9ce0"
echo "Verified 9 pinned Quaternius CC0 nature models."
