#!/usr/bin/env bash
# Build the Windows release of Wobble Wheels locally: the same job as
# .github/workflows/windows-installer.yml (release plan, phase R4).
#
#   scripts/build.sh                     version from project.godot, or 0.0.0
#   scripts/build.sh --version 0.1.0     stamp this version
#   scripts/build.sh --no-installer      export and zip only, skip Inno Setup
#
# The game icon comes from assets/icon/icon.svg; packaging/windows/icon.ico is
# re-rendered from it when the SVG is newer (tools/make_icons.sh).
#
# Output, in export/installer/:
#   WobbleWheels-X.Y.Z-windows-portable.zip
#   WobbleWheels-X.Y.Z-windows-setup.exe
#
# Inno Setup runs only on Windows. On Windows (Git Bash) the script uses the
# installed ISCC.exe and then installs, launches and uninstalls the game as a
# test, like the workflow. On macOS and Linux it compiles the installer in the
# amake/innosetup Docker image (Inno Setup under Wine), pinned by digest; the
# install test needs Windows and is skipped there.
#
# The version is stamped into project.godot and export_presets.cfg for the
# export and put back afterwards, so the working tree is left as it was.
set -euo pipefail

cd "$(dirname "$0")/.."

GODOT="${GODOT:-godot}"
GODOT_VERSION="4.7.2"
ISS="packaging/windows/wobble-wheels.iss"
OUT="export/installer"
WIN="export/windows"
LOGS=".godot/build-logs"
# Inno Setup 6 under Wine. Update the digest deliberately, never float the tag.
INNO_IMAGE="amake/innosetup:innosetup6@sha256:8ad16e054eba11a6a1c1e0aed42e566a3b5b062f2210981355a25ea2240d55d6"

version=""
installer=1
while [[ $# -gt 0 ]]; do
	case "$1" in
		--version) version="${2:-}"; shift 2 ;;
		--version=*) version="${1#*=}"; shift ;;
		--no-installer) installer=0; shift ;;
		-h|--help) sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
		*) echo "Unknown option: $1 (try --help)" >&2; exit 2 ;;
	esac
done

step() { printf '\n== %s\n' "$*"; }
fail() { echo "build.sh: $*" >&2; exit 1; }

case "$(uname -s)" in
	MINGW*|MSYS*|CYGWIN*) on_windows=1 ;;
	*) on_windows=0 ;;
esac

# --- Checks -----------------------------------------------------------------

command -v "$GODOT" >/dev/null 2>&1 || fail "Godot not found. Install it with: brew install --cask godot (or set GODOT=/path/to/godot)"
have="$("$GODOT" --version | cut -d. -f1-3)"
[[ "$have" == "$GODOT_VERSION" ]] || fail "need Godot $GODOT_VERSION, found $have"

if [[ -z "$version" ]]; then
	version="$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot | head -1)"
	version="${version:-0.0.0}"
fi
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || fail "version must look like 1.2.3, got '$version'"

mkdir -p "$LOGS" "$OUT" "$WIN"

# --- Icon -------------------------------------------------------------------

# icon.ico is committed (CI uses it as is). Rebuild it here when the master
# SVG is newer, if the tools are installed; otherwise keep the committed one.
ICON_SVG="assets/icon/icon.svg"
ICON_ICO="packaging/windows/icon.ico"
if [[ ! -f "$ICON_ICO" || "$ICON_SVG" -nt "$ICON_ICO" ]]; then
	step "Rendering the app icon"
	if command -v rsvg-convert >/dev/null 2>&1 && command -v magick >/dev/null 2>&1; then
		tools/make_icons.sh
	elif [[ -f "$ICON_ICO" ]]; then
		echo "rsvg-convert or magick missing: using the committed $ICON_ICO, which is older than $ICON_SVG"
	else
		fail "$ICON_ICO is missing; install librsvg and imagemagick and run tools/make_icons.sh"
	fi
fi

# --- Stamp the version (restored on exit) -----------------------------------

step "Stamping version $version"
backup="$(mktemp -d "${TMPDIR:-/tmp}/wobblewheels-build.XXXXXX")"
cp project.godot export_presets.cfg "$backup/"
restore() {
	cp "$backup/project.godot" "$backup/export_presets.cfg" . 2>/dev/null || true
	rm -rf "$backup"
}
trap restore EXIT

python3 - "$version" <<'PY'
import re, sys
v = sys.argv[1]
with open("project.godot") as f:
    p = f.read()
if 'config/version=' in p:
    p = re.sub(r'config/version="[^"]*"', f'config/version="{v}"', p)
else:
    p = p.replace("[application]\n", f'[application]\n\nconfig/version="{v}"\n', 1)
with open("project.godot", "w") as f:
    f.write(p)

with open("export_presets.cfg") as f:
    e = f.read()
e = e.replace("application/modify_resources=false", "application/modify_resources=true")
for key in ("file_version", "product_version"):
    line = f'application/{key}="{v}.0"'
    if f"application/{key}=" in e:
        e = re.sub(rf'application/{key}="[^"]*"', line, e)
    else:
        e = e.replace("application/product_name=", line + "\napplication/product_name=", 1)
with open("export_presets.cfg", "w") as f:
    f.write(e)
PY

# --- Export -----------------------------------------------------------------

# Godot exits 0 even after errors, so the logs are checked by hand. The
# "resources still in use at exit" line is a harmless headless leftover.
check_log() {
	if grep -nE "SCRIPT ERROR|^ERROR:" "$1" | grep -v "resources still in use at exit"; then
		fail "errors in $1"
	fi
}

step "Importing"
"$GODOT" --headless --path . --import >"$LOGS/import.log" 2>&1
check_log "$LOGS/import.log"

step "Exporting the Windows preset"
rm -f "$WIN"/*
"$GODOT" --headless --path . --export-release "Windows" "$PWD/$WIN/WobbleWheels.exe" >"$LOGS/export.log" 2>&1
check_log "$LOGS/export.log"
[[ -f "$WIN/WobbleWheels.exe" ]] || fail "no WobbleWheels.exe was exported (are the $GODOT_VERSION export templates installed?)"

# Put the tracked files back now; the export is done.
restore
trap - EXIT

# --- Portable zip -----------------------------------------------------------

step "Zipping the portable build"
zip_path="$OUT/WobbleWheels-$version-windows-portable.zip"
rm -f "$zip_path"
python3 - "$WIN" "$zip_path" <<'PY'
import os, sys, zipfile
src, dst = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(dst, "w", zipfile.ZIP_DEFLATED) as z:
    for name in sorted(os.listdir(src)):
        z.write(os.path.join(src, name), name)
PY

# --- Installer --------------------------------------------------------------

setup_path="$OUT/WobbleWheels-$version-windows-setup.exe"
if [[ $installer -eq 1 ]]; then
	step "Compiling the installer"
	rm -f "$setup_path"
	# Relative to the .iss, so the same path works on Windows and under Wine.
	icon_arg=("/DIconFile=icon.ico")
	# Paths in the .iss default to the repository's export folders, relative
	# to the script, so no absolute path has to cross into Windows or Wine.
	if [[ $on_windows -eq 1 ]]; then
		iscc="${ISCC:-/c/Program Files (x86)/Inno Setup 6/ISCC.exe}"
		[[ -x "$iscc" ]] || fail "Inno Setup 6 not found at $iscc (install it from jrsoftware.org, or set ISCC=)"
		"$iscc" "/DAppVersion=$version" "${icon_arg[@]+"${icon_arg[@]}"}" "$ISS" >"$LOGS/iscc.log" 2>&1 || { cat "$LOGS/iscc.log"; fail "ISCC failed"; }
	elif command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
		docker run --rm --platform linux/amd64 -v "$PWD:/work" -w /work "$INNO_IMAGE" \
			"/DAppVersion=$version" "${icon_arg[@]+"${icon_arg[@]}"}" "$ISS" >"$LOGS/iscc.log" 2>&1 \
			|| { cat "$LOGS/iscc.log"; fail "ISCC in Docker failed"; }
	else
		fail "no way to run Inno Setup here: start Docker, run this on Windows, or pass --no-installer"
	fi
	[[ -f "$setup_path" ]] || fail "ISCC finished but $setup_path is missing (see $LOGS/iscc.log)"
fi

# --- Install test (Windows only) --------------------------------------------

if [[ $installer -eq 1 && $on_windows -eq 1 ]]; then
	step "Installing, launching and uninstalling"
	dir="$(cygpath -u "$LOCALAPPDATA")/Programs/Wobble Wheels"
	menu="$(cygpath -u "$APPDATA")/Microsoft/Windows/Start Menu/Programs/Wobble Wheels/Wobble Wheels.lnk"
	"$setup_path" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART
	[[ -f "$dir/WobbleWheels.exe" ]] || fail "game not installed to $dir"
	[[ -f "$menu" ]] || fail "no Start menu shortcut"
	"$dir/WobbleWheels.exe" --headless --quit-after 120 >"$LOGS/run.log" 2>&1 || true
	check_log "$LOGS/run.log"
	"$dir/unins000.exe" /VERYSILENT /SUPPRESSMSGBOXES
	sleep 3
	[[ ! -f "$dir/WobbleWheels.exe" ]] || fail "uninstall left the game behind"
	[[ ! -f "$menu" ]] || fail "uninstall left the Start menu shortcut"
elif [[ $installer -eq 1 ]]; then
	echo
	echo "Install test skipped: it needs Windows. The GitHub workflow runs it."
fi

# --- Summary ----------------------------------------------------------------

step "Done"
for f in "$zip_path" "$setup_path"; do
	[[ -f "$f" ]] || continue
	if command -v shasum >/dev/null 2>&1; then
		sum="$(shasum -a 256 "$f" | cut -d' ' -f1)"
	else
		sum="$(sha256sum "$f" | cut -d' ' -f1)"
	fi
	printf '%s  %s  (%s)\n' "$sum" "$f" "$(du -h "$f" | cut -f1)"
done
