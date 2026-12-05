#!/bin/sh
# Zenyth for Linux and macOS.
#
#   curl -fsSL https://zenyth-ai.com/install.sh | sh
#
# This only delivers the program. On Linux it downloads the latest release
# into a temporary folder and hands over to `zenyth setup`, which asks your
# name, signs you in, picks a provider and a model, and puts the window and
# the terminal where you choose. On a Mac it puts Zenyth.app in
# Applications and the terminal in ~/.local/share/zenyth/bin, then opens
# the app, which asks the same questions the first time it starts. Nothing
# needs root.
#
# ZENYTH_DOWNLOAD           a different archive (on a Mac, disk image), as
#                             a URL or a local path
# ZENYTH_DOWNLOAD_TERMINAL  on a Mac, a different terminal, likewise
# ZENYTH_APPLICATIONS       on a Mac, the folder the app goes in; by default
#                             /Applications, or ~/Applications when that is
#                             not yours to write to
# ZENYTH_NO_SETUP           set to anything to unpack and stop, for
#                             unattended use

set -eu

printf '\n  \033[38;5;69mZenyth\033[0m  \033[2mfetching the latest release\033[0m\n'

staging="$(mktemp -d)"
cleanup() {
    if [ -d "$staging/disk" ]; then
        hdiutil detach -quiet -force "$staging/disk" 2>/dev/null || true
    fi
    rm -rf "$staging"
}
trap cleanup EXIT

# fetch <URL or path> <where to put it>
fetch() {
    if [ -f "$1" ]; then
        cp "$1" "$2"
    elif command -v curl >/dev/null 2>&1; then
        curl -fsSL "$1" -o "$2"
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$2" "$1"
    else
        echo "  Need curl or wget to download Zenyth." >&2
        exit 1
    fi
}

latest=https://github.com/zenyth-ai/zenyth-app/releases/latest/download

if [ "$(uname -s)" = Darwin ]; then
    # Asked of the hardware: a shell under Rosetta says x86_64 on Apple
    # silicon too.
    if [ "$(sysctl -n hw.optional.arm64 2>/dev/null)" != 1 ]; then
        echo "  Zenyth for Mac needs Apple silicon (M1 or later)." >&2
        exit 1
    fi
    fetch "${ZENYTH_DOWNLOAD:-$latest/zenyth-macos-arm64.dmg}" "$staging/zenyth.dmg"
    fetch "${ZENYTH_DOWNLOAD_TERMINAL:-$latest/zenyth-macos-arm64}" "$staging/zenyth"

    # An administrator's account can write to /Applications without sudo;
    # anyone else gets their own Applications folder.
    apps="${ZENYTH_APPLICATIONS:-/Applications}"
    if [ -z "${ZENYTH_APPLICATIONS:-}" ] && [ ! -w "$apps" ]; then
        apps="$HOME/Applications"
    fi
    mkdir -p "$apps"
    app="$apps/Zenyth.app"

    # Copied in beside the old one and swapped by renaming, so a Zenyth
    # that is open keeps running from what it started with, and an old copy
    # macOS will not let go of is left whole rather than half deleted.
    new="$apps/.Zenyth.app.new"
    old="$apps/.Zenyth.app.old"
    mkdir "$staging/disk"
    hdiutil attach -nobrowse -noautoopen -readonly -quiet -mountpoint "$staging/disk" "$staging/zenyth.dmg"
    if [ ! -d "$staging/disk/Zenyth.app" ]; then
        echo "  The download did not contain Zenyth.app." >&2
        exit 1
    fi
    rm -rf "$new" "$old" 2>/dev/null || true
    ditto "$staging/disk/Zenyth.app" "$new"
    hdiutil detach -quiet "$staging/disk"
    rmdir "$staging/disk"
    if [ -e "$app" ] && ! mv "$app" "$old" 2>/dev/null; then
        rm -rf "$new"
        echo "  macOS would not let this replace $app. Allow your terminal under" >&2
        echo "  System Settings › Privacy & Security › App Management, or delete" >&2
        echo "  the old Zenyth yourself, then run this again." >&2
        exit 1
    fi
    mv "$new" "$app"
    if [ -e "$old" ] && ! rm -rf "$old" 2>/dev/null; then
        echo "  The old Zenyth is left at $old; delete it once it is closed."
    fi

    # The same place `zenyth setup` puts it, which is where updates look.
    bin="$HOME/.local/share/zenyth/bin"
    mkdir -p "$bin"
    cp "$staging/zenyth" "$bin/.zenyth.new"
    chmod +x "$bin/.zenyth.new"
    mv -f "$bin/.zenyth.new" "$bin/zenyth"

    # zsh, the Mac's shell, reads ~/.zprofile and not ~/.profile. Making a
    # ~/.bash_profile would hide ~/.profile from bash, so that only gets
    # the line when it is already there.
    case ":$PATH:" in
    *":$bin:"*) ;;
    *)
        case "$(basename "${SHELL:-zsh}")" in
        zsh) profile="$HOME/.zprofile" ;;
        bash) if [ -f "$HOME/.bash_profile" ]; then profile="$HOME/.bash_profile"; else profile="$HOME/.profile"; fi ;;
        *) profile="$HOME/.profile" ;;
        esac
        line="export PATH=\"\$PATH:$bin\""
        grep -qsxF "$line" "$profile" || printf '\n# Zenyth\n%s\n' "$line" >> "$profile"
        ;;
    esac

    printf '  app       %s\n  terminal  %s\n' "$app" "$bin/zenyth"
    if [ -n "${ZENYTH_NO_SETUP:-}" ]; then
        exit 0
    fi
    open "$app"
    printf '  Zenyth is opening. In a new terminal, `zenyth` starts it there too.\n\n'
    exit 0
fi

archive="$staging/zenyth.tar.gz"
fetch "${ZENYTH_DOWNLOAD:-$latest/zenyth-linux-x64.tar.gz}" "$archive"

tar -xzf "$archive" -C "$staging"
exe="$(find "$staging" -type f -name zenyth | head -n 1)"
if [ -z "$exe" ]; then
    echo "  The download did not contain zenyth." >&2
    exit 1
fi
chmod +x "$exe"
[ -f "$(dirname "$exe")/zenyth-gui" ] && chmod +x "$(dirname "$exe")/zenyth-gui"

if [ -n "${ZENYTH_NO_SETUP:-}" ]; then
    echo "  Unpacked to $(dirname "$exe")"
    trap - EXIT
    exit 0
fi

# This script arrived on standard input, so setup has to be pointed at the
# terminal to have anywhere to read the answers from.
"$exe" setup < /dev/tty
