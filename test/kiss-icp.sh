#!/bin/sh
# Acceptance test: on a machine with the dotfiles, kiss-icp builds from source with `make install` (not its PyPI
# package) and shows synthetic scans in its visualizer. Needs an X display, Xvfb in a container.
# Usage: test/kiss-icp.sh OUTPUT_DIR, which gets the visualizer's screenshot as kiss-icp.png
set -eu
out=$1
here=$(cd "$(dirname "$0")" && pwd)
export PATH="$HOME/.local/bin:$HOME/.pixi/bin:$PATH"
step() { printf '\n=== %s\n' "$*"; }

step "clone"
rm -rf "$HOME/kiss-icp"
git clone --quiet --depth 1 https://github.com/PRBonn/kiss-icp.git "$HOME/kiss-icp"
cd "$HOME/kiss-icp"
# Until upstream updates them: scikit-build-core 1.0 turned these deprecated settings into errors
sed -i -e 's/^cmake.minimum-version = "\(.*\)"/cmake.version = ">=\1"/' -e 's/^cmake.verbose = /build.verbose = /' \
  python/pyproject.toml

step "make install, in a venv from uv"
uv venv --quiet
. .venv/bin/activate
python --version
make install >build.log 2>&1 || { tail -40 build.log; exit 1; }
grep -m2 'compiler identification' build.log
kiss_icp_pipeline --version

step "run on synthetic scans"
python "$here/scans.py" "$HOME/scans"
kiss_icp_pipeline "$HOME/scans" | tail -4

step "visualizer"
pip install --quiet polyscope
Xvfb :99 -screen 0 1280x800x24 >/dev/null 2>&1 &
xvfb=$!
sleep 2
DISPLAY=:99 kiss_icp_pipeline --visualize "$HOME/scans" >visualizer.log 2>&1 &
visualizer=$!
sleep 20 # it starts paused, and waits for the user
if ! kill -0 $visualizer 2>/dev/null; then
  cat visualizer.log
  echo "FAIL  the visualizer exited"
  exit 1
fi
DISPLAY=:99 import -window root "$out/kiss-icp.png"
kill $visualizer $xvfb
colors=$(identify -format %k "$out/kiss-icp.png")
if [ "$colors" -lt 100 ]; then
  echo "FAIL  the screenshot has only $colors colors, nothing was drawn"
  exit 1
fi
echo "ok    kiss-icp built from source and drew its visualizer ($colors colors), see $out/kiss-icp.png"
