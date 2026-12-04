#!/bin/bash
# 公证并装订一个 .app 或 .dmg：tools/notarize.sh <path>
# 需要环境变量 NOTARY_KEY_PATH、NOTARY_KEY_ID、NOTARY_ISSUER_ID（App Store Connect API 密钥）。
set -euo pipefail
target="${1:?usage: $0 <app-or-dmg>}"
: "${NOTARY_KEY_PATH:?}" "${NOTARY_KEY_ID:?}" "${NOTARY_ISSUER_ID:?}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
submission="$target"
if [[ "$target" == *.app ]]; then
    # notarytool 不接受 .app 目录，先用 ditto 打包（保留符号链接与元数据）。
    submission="$work/$(basename "$target" .app).zip"
    ditto -c -k --keepParent "$target" "$submission"
fi
xcrun notarytool submit "$submission" --key "$NOTARY_KEY_PATH" --key-id "$NOTARY_KEY_ID" \
    --issuer "$NOTARY_ISSUER_ID" --wait --timeout 30m --output-format json > "$work/result.json"
status="$(plutil -extract status raw -o - "$work/result.json")"
id="$(plutil -extract id raw -o - "$work/result.json")"
echo "notarization $id: $status"
if [[ "$status" != Accepted ]]; then
    xcrun notarytool log "$id" --key "$NOTARY_KEY_PATH" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER_ID" || true
    exit 1
fi
xcrun stapler staple "$target"
xcrun stapler validate "$target"
