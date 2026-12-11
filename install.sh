#!/bin/sh
# Installs or updates Hearthkit, the QuestieDB data addon it reads, and Spoken with its English
# voice packs (about 2.4 GB; SPOKEN=0 skips it), for WoW Forever.
# macOS, Linux and Steam Deck:
#   curl -fsSL https://raw.githubusercontent.com/dncc89/hearthkit/main/install.sh | sh
# When the game isn't found, set WOW_DIR to the "World of Warcraft" folder or WOW_ADDONS to the
# AddOns folder:  curl -fsSL ... | WOW_DIR="/path/to/World of Warcraft" sh
set -eu

REPO=dncc89/hearthkit
QUESTIEDB_VERSION=1.1.11

die() { printf 'Hearthkit: %s\n' "$*" >&2; exit 1; }

# Every "_forever_" folder in the usual places: macOS, Steam (Proton prefixes, including the
# Flatpak Steam and libraries on a Steam Deck SD card), Lutris/Heroic-style prefixes and Wine.
find_forever() {
    for dir in "/Applications/World of Warcraft/_forever_" "$HOME/Applications/World of Warcraft/_forever_"; do
        [ -d "$dir" ] && printf '%s\n' "$dir"
    done
    for prefix in \
        "$HOME"/.local/share/Steam/steamapps/compatdata/*/pfx \
        "$HOME"/.var/app/com.valvesoftware.Steam/.local/share/Steam/steamapps/compatdata/*/pfx \
        /run/media/*/steamapps/compatdata/*/pfx \
        /run/media/*/*/steamapps/compatdata/*/pfx \
        /run/media/*/SteamLibrary/steamapps/compatdata/*/pfx \
        /run/media/*/*/SteamLibrary/steamapps/compatdata/*/pfx \
        "$HOME"/Games/* \
        "$HOME"/Games/Heroic/Prefixes/*/* \
        "$HOME"/.wine
    do
        for dir in "$prefix"/drive_c/Program\ Files*/World\ of\ Warcraft/_forever_; do
            [ -d "$dir" ] && printf '%s\n' "$dir"
        done
    done
    return 0
}

addons_folder() {
    if [ -n "${WOW_ADDONS:-}" ]; then
        printf '%s\n' "$WOW_ADDONS"
        return
    fi
    if [ -n "${WOW_DIR:-}" ]; then
        [ -d "$WOW_DIR/_forever_" ] || die "no _forever_ folder in WOW_DIR ($WOW_DIR)"
        printf '%s\n' "$WOW_DIR/_forever_/Interface/AddOns"
        return
    fi
    found=$(find_forever)
    count=$(printf '%s' "$found" | grep -c . || true)
    if [ "$count" -eq 0 ]; then
        die "couldn't find WoW Forever. Rerun with WOW_DIR set to your World of Warcraft folder."
    elif [ "$count" -gt 1 ]; then
        printf '%s\n' "$found" >&2
        die "found more than one WoW Forever install (above). Rerun with WOW_DIR set to one of them, without /_forever_."
    fi
    printf '%s\n' "$found/Interface/AddOns"
}

unpack_zip() {
    if command -v unzip >/dev/null 2>&1; then
        unzip -q "$1" -d "$2"
    elif command -v bsdtar >/dev/null 2>&1; then
        bsdtar -xf "$1" -C "$2"
    elif command -v python3 >/dev/null 2>&1; then
        python3 -m zipfile -e "$1" "$2"
    else
        die "need unzip, bsdtar or python3 to unpack QuestieDB"
    fi
}

# Replaces $1/$2 with the folder $3; a symlinked folder (a development checkout) is left alone.
replace_folder() {
    if [ -L "$1/$2" ]; then
        echo "skipped $2: $1/$2 is a symlink"
        return 1
    fi
    rm -rf "${1:?}/$2"
    cp -R "$3" "$1/$2"
}

addons=$(addons_folder)
mkdir -p "$addons"
echo "AddOns folder: $addons"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

curl -fsSL "https://github.com/$REPO/archive/refs/heads/main.tar.gz" | tar -xz -C "$tmp"
if replace_folder "$addons" Hearthkit "$tmp/hearthkit-main/Hearthkit"; then
    version=$(sed -n 's/^## Version: *//p' "$addons/Hearthkit/Hearthkit.toc" | tr -d '\r')
    echo "installed Hearthkit $version"
fi

if grep -Eq "^## Version: $QUESTIEDB_VERSION[[:space:]]*\$" "$addons/QuestieDB/QuestieDB_Forever.toc" 2>/dev/null; then
    echo "QuestieDB $QUESTIEDB_VERSION already installed"
else
    url="https://github.com/Questie/QuestieDB/releases/download/v$QUESTIEDB_VERSION/QuestieDB-$QUESTIEDB_VERSION-Forever.zip"
    curl -fsSL "$url" -o "$tmp/QuestieDB.zip"
    mkdir "$tmp/questiedb"
    unpack_zip "$tmp/QuestieDB.zip" "$tmp/questiedb"
    replace_folder "$addons" QuestieDB "$tmp/questiedb/QuestieDB" && echo "installed QuestieDB $QUESTIEDB_VERSION"
fi

# Spoken from its pack server (spoken.py, shipped in the repo), unless SPOKEN=0 or Spoken Manager
# looks after this folder (its .spoken-manager folder); SPOKEN=force installs over the Manager's.
spoken=${SPOKEN:-1}
if [ "$spoken" = 0 ]; then
    echo "skipped Spoken (SPOKEN=0)"
elif [ -d "$addons/.spoken-manager" ] && [ "$spoken" != force ]; then
    echo "skipped Spoken: Spoken Manager installs it here (SPOKEN=force to install anyway)"
elif ! command -v python3 >/dev/null 2>&1; then
    echo "skipped Spoken: it needs python3" >&2
else
    python3 "$tmp/hearthkit-main/spoken.py" "$addons"
fi

echo "Done. Restart the game if it is running."
