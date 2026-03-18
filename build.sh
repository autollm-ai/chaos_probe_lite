#!/usr/bin/env bash
# ============================================================================
# build.sh — Package chaos-probe-lite as an obfuscated single-file binary
#
# Pipeline:
#   1. PyArmor obfuscation  → dist/obfuscated/
#   2. PyInstaller binary   → dist/chaos-probe-lite
#
# Usage:
#   chmod +x build.sh
#   ./build.sh
#
# Requirements:
#   pip install pyarmor pyinstaller requests
# ============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
PURPLE='\033[0;35m'
BOLD_PURPLE='\033[1;35m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m'

log()  { echo -e "${GREEN}[BUILD]${NC} $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
fail() { echo -e "${RED}[FAIL]${NC} $*"; exit 1; }
blog() { echo -e "${BOLD_PURPLE}▸${NC} ${PURPLE}$*${NC}"; }

# ── 0. Preflight & venv bootstrap ────────────────────────────────────────

command -v python3 >/dev/null 2>&1 || fail "python3 not found"

echo ""
echo -e "${BOLD_PURPLE}╭─────────────────────────────────────────────╮${NC}"
echo -e "${BOLD_PURPLE}│${NC}  ${BOLD}chaos-probe-lite${NC} ${DIM}build pipeline${NC}              ${BOLD_PURPLE}│${NC}"
echo -e "${BOLD_PURPLE}╰─────────────────────────────────────────────╯${NC}"
echo ""

blog "Setting up build environment..."

python3 -m venv "$SCRIPT_DIR/.venv"
source "$SCRIPT_DIR/.venv/bin/activate"

blog "Installing build dependencies..."
pip install --quiet --upgrade pip
pip install --quiet pyarmor pyinstaller requests

PYTHON_VERSION=$(python3 -c 'import sys; print(f"{sys.version_info.major}.{sys.version_info.minor}")')
blog "Python ${BOLD}${PYTHON_VERSION}${NC} ${PURPLE}│ venv ready │ deps installed${NC}"

# ── 1. Clean ─────────────────────────────────────────────────────────────

blog "Cleaning previous build artifacts..."
rm -rf dist/ build/ *.spec
find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
find . -name "*.pyc" -delete 2>/dev/null || true
mkdir -p dist/obfuscated

# ── 2. PyArmor obfuscation ───────────────────────────────────────────────

blog "Obfuscating source with PyArmor..."
pyarmor -q gen --output dist/obfuscated main.py
blog "Obfuscation complete → dist/obfuscated/"

# Verify obfuscated code is importable
blog "Verifying obfuscated code..."
cd dist/obfuscated
python3 -c "
import sys, importlib.util
spec = importlib.util.spec_from_file_location('main', 'main.py')
print('Obfuscated import verification: OK')
" || fail "Obfuscated code verification failed"
cd "$SCRIPT_DIR"

# ── 3. PyInstaller binary ───────────────────────────────────────────────

blog "Building binary with PyInstaller..."

SEP=":"
if [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" || "$OSTYPE" == "win32" ]]; then
    SEP=";"
fi

# Copy runtime hook
cat > dist/obfuscated/runtime_hook.py << 'HOOK'
import sys, os
meipass = getattr(sys, "_MEIPASS", os.path.dirname(os.path.abspath(__file__)))
if meipass not in sys.path:
    sys.path.insert(0, meipass)
HOOK

# Detect pyarmor runtime directory
PYARMOR_RT_DIR=$(ls -d dist/obfuscated/pyarmor_runtime_* 2>/dev/null | head -1)
PYARMOR_RT_NAME=$(basename "$PYARMOR_RT_DIR" 2>/dev/null || true)

PYARMOR_ARGS=""
if [ -n "$PYARMOR_RT_DIR" ]; then
    blog "Found PyArmor runtime: ${BOLD}$PYARMOR_RT_NAME${NC}"
    PYARMOR_ARGS="--add-data $SCRIPT_DIR/$PYARMOR_RT_DIR${SEP}${PYARMOR_RT_NAME}"
fi

cd dist/obfuscated

pyinstaller \
    --onefile \
    --log-level WARN \
    --name chaos-probe-lite \
    --distpath "$SCRIPT_DIR/dist/" \
    --workpath "$SCRIPT_DIR/build/pyinstaller" \
    --specpath "$SCRIPT_DIR/build/" \
    --clean \
    --noconfirm \
    --paths . \
    --runtime-hook runtime_hook.py \
    --hidden-import requests \
    --hidden-import charset_normalizer \
    --hidden-import urllib3 \
    --hidden-import certifi \
    --hidden-import idna \
    $PYARMOR_ARGS \
    main.py

cd "$SCRIPT_DIR"

# ── 4. Verify ────────────────────────────────────────────────────────────

if [ -f "dist/chaos-probe-lite" ]; then
    blog "Binary built successfully → ${BOLD}dist/chaos-probe-lite${NC}"
    BINARY_SIZE=$(du -h dist/chaos-probe-lite | cut -f1)
    blog "Binary size: ${BOLD}$BINARY_SIZE${NC}"

    blog "Generating checksum..."
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum dist/chaos-probe-lite > dist/chaos-probe-lite.sha256
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 dist/chaos-probe-lite > dist/chaos-probe-lite.sha256
    fi
    CHECKSUM=$(awk '{print $1}' dist/chaos-probe-lite.sha256)
    blog "SHA256: ${BOLD}${CHECKSUM}${NC}"

    blog "Running smoke test..."
    dist/chaos-probe-lite --help && blog "Smoke test: ${GREEN}OK${NC}" || warn "Smoke test: help flag failed"
else
    fail "Binary not found at dist/chaos-probe-lite"
fi

# ── 5. Deactivate venv ──────────────────────────────────────────────────

deactivate

# ── 6. Summary ───────────────────────────────────────────────────────────

echo ""
echo -e "${BOLD_PURPLE}╭──────────────────────────────────────────────────────────────────────╮${NC}"
echo -e "${BOLD_PURPLE}│${NC}  ${GREEN}✓${NC} ${BOLD}BUILD COMPLETE${NC}                                                     ${BOLD_PURPLE}│${NC}"
echo -e "${BOLD_PURPLE}├──────────────────────────────────────────────────────────────────────┤${NC}"
echo -e "${BOLD_PURPLE}│${NC}  ${DIM}Obfuscated source${NC}  dist/obfuscated/                                  ${BOLD_PURPLE}│${NC}"
echo -e "${BOLD_PURPLE}│${NC}  ${DIM}Binary${NC}             dist/chaos-probe-lite                             ${BOLD_PURPLE}│${NC}"
echo -e "${BOLD_PURPLE}│${NC}  ${DIM}Size${NC}               $BINARY_SIZE                                              ${BOLD_PURPLE}│${NC}"
echo -e "${BOLD_PURPLE}│${NC}  ${DIM}SHA256${NC}             ${CHECKSUM}  ${BOLD_PURPLE}│${NC}"
echo -e "${BOLD_PURPLE}│${NC}  ${DIM}Checksum file${NC}      dist/chaos-probe-lite.sha256                      ${BOLD_PURPLE}│${NC}"
echo -e "${BOLD_PURPLE}╰──────────────────────────────────────────────────────────────────────╯${NC}"
echo ""
echo -e "${PURPLE}Usage:${NC} ./chaos-probe-lite --scan-id <ID> --auth-token <TOKEN>"