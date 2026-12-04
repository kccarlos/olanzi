#!/bin/bash
# 输出 kccarlos/homebrew-tap 的 Casks/olanzi-open.rb：tools/render-cask.sh <version> <sha256>
set -euo pipefail
version="${1:?usage: $0 <version> <sha256>}"
sha256="${2:?usage: $0 <version> <sha256>}"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "bad version: $version" >&2; exit 1; }
[[ "$sha256" =~ ^[0-9a-f]{64}$ ]] || { echo "bad sha256" >&2; exit 1; }
cat <<CASK
cask "olanzi-open" do
  version "$version"
  sha256 "$sha256"

  url "https://github.com/kccarlos/olanzi/releases/download/v#{version}/Olanzi-Open-#{version}-arm64.dmg"
  name "Olanzi Open"
  desc "Open-source driver and keymap editor for the Ulanzi Vibe Key (AU05)"
  homepage "https://github.com/kccarlos/olanzi"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: :sonoma

  app "Olanzi Open.app"

  uninstall quit: "com.github.kccarlos.olanzi-open"

  zap trash: [
    "~/Library/Application Support/Olanzi",
    "~/Library/Logs/Olanzi Open",
    "~/Library/Preferences/com.github.kccarlos.olanzi-open.plist",
  ]
end
CASK
