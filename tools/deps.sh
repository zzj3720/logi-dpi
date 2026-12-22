#!/bin/sh
# Fetch the desktop suite and its exact Invar revision.
# Compatible with an existing git checkout or a symlinked local invar checkout.
set -e
REV=f07ad4c7153d392b544f82e151d8f72a4b16563f
ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
DIR="$ROOT/deps/invar"
REPO="${INVAR_REPO:-https://github.com/AFK-surf/invar.git}"

if [ -L "$DIR" ]; then
  if [ ! -d "$DIR" ]; then
    echo "deps: broken symlink at $DIR" >&2
    exit 1
  fi
  if git -C "$DIR" rev-parse --git-dir >/dev/null 2>&1; then
    CUR_FULL="$(git -C "$DIR" rev-parse HEAD 2>/dev/null || true)"
    if [ "$CUR_FULL" != "$REV" ] && [ "${INVAR_ALLOW_ANY_REV:-0}" != "1" ]; then
      echo "deps: symlinked deps/invar is at ${CUR_FULL:-unknown}, expected $REV (set INVAR_ALLOW_ANY_REV=1 to override)" >&2
      exit 1
    fi
  fi
  CUR="$(git -C "$DIR" rev-parse --short HEAD 2>/dev/null || echo external)"
  echo "deps: using symlinked deps/invar at $CUR"
elif [ -d "$DIR/.git" ] || [ -f "$DIR/.git" ]; then
  CUR="$(git -C "$DIR" rev-parse HEAD 2>/dev/null || true)"
  if [ "$CUR" != "$REV" ]; then
    git -C "$DIR" fetch -q origin "$REV" || git -C "$DIR" fetch -q origin
    git -C "$DIR" checkout -q "$REV"
  fi
  echo "deps: deps/invar at $(git -C "$DIR" rev-parse --short HEAD)"
else
  mkdir -p "$(dirname -- "$DIR")"
  git init -q "$DIR"
  git -C "$DIR" remote add origin "$REPO"
  git -C "$DIR" fetch -q --depth 1 origin "$REV"
  git -C "$DIR" checkout -q "$REV"
  echo "deps: deps/invar at $(git -C "$DIR" rev-parse --short HEAD)"
fi

case "$(uname -s)" in
  MINGW*|MSYS*) sh "$DIR/packages/host/tools/fetch-webview2.sh" ;;
esac

# Resolve the suite against the same local Invar packages as the host (including WebView2).
SUITE=f4129000f5771a5e1e0c2ab0eb09b5f63e01d7ba
UI="$(dirname "$DIR")/invar-component"
if [ ! -d "$UI/.git" ]; then
  git init -q "$UI"
  git -C "$UI" remote add origin https://github.com/AFK-surf/invar-component.git
fi
if [ "$(git -C "$UI" rev-parse HEAD 2>/dev/null || true)" != "$SUITE" ]; then
  git -C "$UI" fetch -q --depth 1 origin "$SUITE"
  git -C "$UI" checkout -q "$SUITE"
fi
git -C "$UI" show HEAD:pion.toml | sed -E 's@\{ git = "https://github.com/AFK-surf/invar.git", rev = "'$REV'", subdir = "packages/([^"]+)" \}@{ path = "../invar/packages/\1" }@g' > "$UI/pion.toml.tmp"
mv "$UI/pion.toml.tmp" "$UI/pion.toml"
