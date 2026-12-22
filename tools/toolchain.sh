#!/usr/bin/env bash
# Use the same prebuilt Pion release on all desktop hosts, with its own std and runtime.
set -euo pipefail
rev=8ae636cf0ed57fc158bce031ab671d1fab803cde
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) platform=darwin-arm64 ;;
  Linux-x86_64) platform=linux-x86_64 ;;
  MINGW*-x86_64|MSYS*-x86_64) platform=windows-x86_64 ;;
  *) echo "Unsupported host" >&2; exit 1 ;;
esac
ext=tar.gz
suffix=
if [[ "$platform" == windows-* ]]; then ext=zip; suffix=.exe; fi
file="pion-$rev-$platform.$ext"
url="https://github.com/AFK-surf/pion/releases/download/ci-toolchains-${rev:0:1}/$file"
dir="$PWD/out/sdk-$rev"
mkdir -p "$dir"
cd "$dir"
curl -fsSL --retry 3 "$url.sha256" -o checksum
curl -fsSL --retry 3 "$url" -o "$file"
expected=$(awk 'NR==1{print $1}' checksum)
[[ "$expected" =~ ^[0-9a-fA-F]{64}$ ]]
if command -v sha256sum >/dev/null; then
  echo "$expected  $file" | sha256sum -c -
else
  echo "$expected  $file" | shasum -a 256 -c -
fi
if [[ "$ext" == zip ]]; then
  powershell.exe -NoProfile -NonInteractive -Command "Expand-Archive -LiteralPath '$file' -DestinationPath . -Force -ErrorAction Stop"
else
  tar -xzf "$file"
fi
for sdk in "$dir"/pion-*/; do
  if [[ -f "$sdk/bin/pionc$suffix" ]]; then
    "$sdk/bin/pionc$suffix" --version
    {
      echo "PION_SRC=${sdk%/}"
      echo "PIONC=${sdk}bin/pionc$suffix"
      echo "PION_QBE=${sdk}bin/qbe$suffix"
    } >> "${GITHUB_ENV:?set GITHUB_ENV to the path of the environment file}"
    exit 0
  fi
done
exit 1
