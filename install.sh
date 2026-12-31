#!/usr/bin/env bash
# sisi installer: OpenConnect from Homebrew plus one script on your PATH.
set -euo pipefail

REPO_URL="https://raw.githubusercontent.com/arastu/sisi/main"
die() { echo "✗ $*" >&2; exit 1; }

main() {
  [[ "$(uname)" == "Darwin" ]] || die "sisi requires macOS"
  command -v brew >/dev/null || die "Homebrew is required: https://brew.sh"
  command -v python3 >/dev/null || die "python3 is required: brew install python"

  if ! command -v openconnect >/dev/null; then
    echo "→ Installing openconnect"
    brew install openconnect
  fi

  local bin tmp src
  bin="$(brew --prefix)/bin"
  tmp="$(mktemp)"
  src="$(dirname "${BASH_SOURCE[0]:-/nonexistent/x}")/sisi"
  if [[ -f "$src" ]]; then
    cp "$src" "$tmp"
  else
    curl -fsSL "$REPO_URL/sisi" -o "$tmp" || die "Download failed"
  fi
  install -m 755 "$tmp" "$bin/sisi"
  rm -f "$tmp"
  echo "✓ Installed $bin/sisi"

  "$bin/sisi" setup
  echo
  echo "Next:"
  echo "  nano ~/.sisi.conf"
  echo "  sisi connect"
}

main "$@"
