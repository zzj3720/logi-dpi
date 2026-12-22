#!/bin/sh
# Builds MouseDPI.exe on Windows (Git Bash): pionc compiles the Pion side; LLVM clang for the MSVC target (the
# llvm-project release, with Visual Studio Build Tools' MSVC libraries and the Windows SDK) compiles invar's Windows
# host (written for MSVC: WRL, WinRT, Windows SDK), hidpp_core.c + hidpp_win.c, and the Pion runtime, and links with
# lld (tools/win-cc.c turns pionc's GCC-style link flags into MSVC ones).
#   PIONC=<pionc.exe> PION_QBE=<qbe.exe> PION_SRC=<pion checkout> [LLVM_BIN=<dir with clang.exe>] sh tools/build-win.sh
set -e
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
OUT="$ROOT/out"
mkdir -p "$OUT"
LLVM_BIN="${LLVM_BIN:-/c/Program Files/LLVM/bin}"
if [ ! -x "$LLVM_BIN/clang.exe" ] && [ -x "/c/Users/3720/Apps/llvm/bin/clang.exe" ]; then
  LLVM_BIN="/c/Users/3720/Apps/llvm/bin"
fi
export PATH="$LLVM_BIN:$PATH"

if [ -z "${PION_SRC:-}" ]; then
  for cand in /c/Users/3720/Apps/pionws/pion-8ae636cf/pion-*-windows-x86_64 /c/Users/3720/Apps/pionws/pion-8ae636cf /c/Users/3720/Apps/pionws/pion; do
    if [ -f "$cand/bin/pionc.exe" ] || [ -f "$cand/out/pionc.exe" ]; then
      PION_SRC="$cand"
      break
    fi
  done
fi
PION_SRC="${PION_SRC:-/c/Users/3720/Apps/pionws/pion}"

if [ -f "$PION_SRC/bin/pionc.exe" ]; then
  PIONC="${PIONC:-$PION_SRC/bin/pionc.exe}"
  export PION_QBE="${PION_QBE:-$PION_SRC/bin/qbe.exe}"
  RT_DIR="${RT_DIR:-$PION_SRC/share/pion/runtime}"
else
  PIONC="${PIONC:-$PION_SRC/out/pionc.exe}"
  export PION_QBE="${PION_QBE:-$PION_SRC/out/qbe.exe}"
  RT_DIR="${RT_DIR:-$PION_SRC/runtime}"
fi

echo "build-win: PION_SRC=$PION_SRC PIONC=$PIONC RT_DIR=$RT_DIR"

sh "$ROOT/tools/deps.sh"

cd "$ROOT"
echo "=== Compiling Windows resources (icon #1 + INVAR_ENV/MBUI_ENV) ==="
"$LLVM_BIN/llvm-rc.exe" -I "$(cygpath -w "$ROOT/assets")" -fo "$(cygpath -w "$OUT/app.res")" "$(cygpath -w "$ROOT/assets/app.rc")"

export CC="$(cygpath -w "$LLVM_BIN/clang.exe")"
export CXX="$(cygpath -w "$LLVM_BIN/clang++.exe")"
export PION_WIN_ABI=msvc
export PION_RT_LIB=""
export CPATH="$(cygpath -w "$RT_DIR")"
export PION_TARGET=amd64_win

"${PIONC:-pionc}" build --release -o "$OUT/MouseDPI.exe" pion/cmd/mousedpi
cp assets/mouse.png "$OUT/mouse.png"
echo "built $OUT/MouseDPI.exe"
