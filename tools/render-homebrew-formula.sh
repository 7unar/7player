#!/usr/bin/env bash
#
# Render the Homebrew formula (Formula/seven-player.rb) for a 7player release.
#
# Because Ruby class names cannot start with a digit, the formula is named
# `seven-player.rb` (`class SevenPlayer < Formula`, matching Cargo.toml) and
# installs the `7player` binary. Pair it with a symlink alias
# `Aliases/7player -> ../Formula/seven-player.rb` in a tap repository (for
# example `7unar/homebrew-tap`) so users can install via either:
#
#   brew install 7unar/tap/7player
#   brew install 7unar/tap/seven-player

set -euo pipefail

REPO="7unar/7player"
VERSION=""
DARWIN_ARM64_SHA=""
DARWIN_X86_64_SHA=""
LINUX_X86_64_SHA=""

usage() {
    cat <<'EOF' >&2
Usage:
  render-homebrew-formula.sh \
    --version <semver> \
    --darwin-arm64-sha <sha256> \
    --darwin-x86_64-sha <sha256> \
    --linux-x86_64-sha <sha256> \
    [--repo <owner/repo>]
EOF
    exit 1
}

validate_sha256() {
    case "$2" in
        *[!0-9a-fA-F]* | "")
            printf 'render-homebrew-formula.sh: invalid %s: %s\n' "$1" "$2" >&2
            exit 1
            ;;
    esac
    if [ "${#2}" -ne 64 ]; then
        printf 'render-homebrew-formula.sh: %s must be 64 hex characters (got %d)\n' "$1" "${#2}" >&2
        exit 1
    fi
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --repo)
            [ "$#" -ge 2 ] || usage
            REPO="$2"
            shift 2
            ;;
        --version)
            [ "$#" -ge 2 ] || usage
            VERSION="${2#v}"
            shift 2
            ;;
        --darwin-arm64-sha)
            [ "$#" -ge 2 ] || usage
            DARWIN_ARM64_SHA="$2"
            shift 2
            ;;
        --darwin-x86_64-sha)
            [ "$#" -ge 2 ] || usage
            DARWIN_X86_64_SHA="$2"
            shift 2
            ;;
        --linux-x86_64-sha)
            [ "$#" -ge 2 ] || usage
            LINUX_X86_64_SHA="$2"
            shift 2
            ;;
        -h | --help)
            usage
            ;;
        *)
            printf 'render-homebrew-formula.sh: unknown argument: %s\n' "$1" >&2
            usage
            ;;
    esac
done

[ -n "$VERSION" ] || usage
validate_sha256 "--darwin-arm64-sha" "$DARWIN_ARM64_SHA"
validate_sha256 "--darwin-x86_64-sha" "$DARWIN_X86_64_SHA"
validate_sha256 "--linux-x86_64-sha" "$LINUX_X86_64_SHA"

BASE_URL="https://github.com/${REPO}/releases/download/v${VERSION}"

cat <<EOF
class SevenPlayer < Formula
  desc "NetEase Cloud Music TUI player written in Rust"
  homepage "https://github.com/${REPO}"
  version "${VERSION}"
  license "MIT"

  on_macos do
    on_arm do
      url "${BASE_URL}/7player-aarch64-apple-darwin.tar.gz"
      sha256 "${DARWIN_ARM64_SHA}"
    end
    on_intel do
      url "${BASE_URL}/7player-x86_64-apple-darwin.tar.gz"
      sha256 "${DARWIN_X86_64_SHA}"
    end
  end

  on_linux do
    on_intel do
      url "${BASE_URL}/7player-x86_64-unknown-linux-gnu.tar.gz"
      sha256 "${LINUX_X86_64_SHA}"
    end
  end

  def install
    bin.install "7player"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/7player --version")
  end
end
EOF
