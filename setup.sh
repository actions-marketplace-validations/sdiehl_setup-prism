#!/usr/bin/env bash
set -euo pipefail

die() {
  echo "::error::setup-prism: $1"
  exit 1
}

as_root() {
  if [[ $EUID -eq 0 ]]; then "$@"; else sudo "$@"; fi
}

case "$RUNNER_OS-$RUNNER_ARCH" in
  macOS-ARM64 | Linux-X64 | Linux-ARM64) ;;
  *) die "no Prism release for $RUNNER_OS $RUNNER_ARCH (macOS arm64, Linux x86_64 and aarch64 only)" ;;
esac

# Native codegen shells out to an LLVM 22 clang. PRISM_CC pins that one over
# whichever clang the runner image has on PATH.
llvm_macos() {
  local cc
  cc=$(brew --prefix llvm@22)/bin/clang
  "$cc" --version 2> /dev/null | grep -q 'version 22\.' || brew install llvm@22
  echo "PRISM_CC=$cc" >> "$GITHUB_ENV"
}

llvm_linux() {
  local prefix=/usr/lib/llvm-22 key=/etc/apt/keyrings/apt.llvm.org.asc codename
  if [[ ! -x $prefix/bin/clang ]]; then
    command -v apt-get > /dev/null || die "no apt-get here: provide an LLVM 22 clang and set llvm: false"
    # shellcheck source=/dev/null
    codename=$(. /etc/os-release && echo "$VERSION_CODENAME")
    as_root mkdir -p "${key%/*}"
    curl -fsSL https://apt.llvm.org/llvm-snapshot.gpg.key | as_root tee "$key" > /dev/null
    echo "deb [signed-by=$key] https://apt.llvm.org/$codename/ llvm-toolchain-$codename-22 main" \
      | as_root tee /etc/apt/sources.list.d/llvm.list > /dev/null
    # Hosted runners carry third-party feeds that intermittently 403. A missing
    # LLVM index still fails the install below.
    as_root apt-get update || echo "::warning::apt-get update reported errors"
    as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y llvm-22 clang-22 lld-22
  fi
  echo "PRISM_CC=$prefix/bin/clang" >> "$GITHUB_ENV"
}

if [[ $INPUT_LLVM == true ]]; then
  case "$RUNNER_OS" in
    macOS) llvm_macos ;;
    Linux) llvm_linux ;;
  esac
fi

bin=$RUNNER_TEMP/prism/bin
[[ $INPUT_VERSION == latest ]] || export PRISM_VERSION=$INPUT_VERSION
curl --proto '=https' --tlsv1.2 -fsSL https://sdiehl.github.io/prism/install.sh \
  | PRISM_NO_NIX=1 PRISM_INSTALL_DIR=$bin sh

echo "$bin" >> "$GITHUB_PATH"
{
  echo "path=$bin/prism"
  echo "version=$("$bin/prism" --version | awk '{print $2}')"
} >> "$GITHUB_OUTPUT"
