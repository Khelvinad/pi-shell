#!/usr/bin/env bash
# Downloads the dotfiles into ~/dotfiles (or updates them) and runs install.sh.
#   bash <(curl -fsSL https://codeberg.org/sarodscommits/IridiumShell/raw/branch/main/bootstrap.sh)
# Extra arguments are passed to install.sh (e.g. --skip-packages, --dry-run).
# Env: DOTFILES_DIR (default ~/dotfiles), DOTFILES_BRANCH (default main).
set -euo pipefail

REPO_SLUG="sarodscommits/IridiumShell"
REPO_URL="https://codeberg.org/$REPO_SLUG.git"
DIR="${DOTFILES_DIR:-$HOME/dotfiles}"
BRANCH="${DOTFILES_BRANCH:-main}"

c_info=$'\e[1;34m' c_warn=$'\e[1;33m' c_err=$'\e[1;31m' c_off=$'\e[0m'
info() { printf '%s==>%s %s\n' "$c_info" "$c_off" "$*"; }
warn() { printf '%s  !%s %s\n' "$c_warn" "$c_off" "$*"; }
die()  { printf '%serror:%s %s\n' "$c_err" "$c_off" "$*" >&2; exit 1; }

[[ $EUID -eq 0 ]] && die "Run as your normal user, not root."
[[ -f /etc/arch-release ]] || die "Only Arch Linux is supported."

need() { command -v "$1" >/dev/null || { info "Installing $2"; sudo pacman -S --needed --noconfirm "$2"; }; }
need git git

clone() {
    git clone --branch "$BRANCH" "$REPO_URL" "$DIR" || die "Could not clone $REPO_URL"
}

if [[ -d "$DIR/.git" ]]; then
    info "Updating $DIR"
    # older installs were cloned from GitHub: point them at Codeberg
    case "$(git -C "$DIR" remote get-url origin 2>/dev/null)" in
        *github.com*sarodscommits/IridumShell*) warn "Moving origin from GitHub to $REPO_URL"
            git -C "$DIR" remote set-url origin "$REPO_URL" ;;
    esac
    git -C "$DIR" fetch origin "$BRANCH" || die "Could not fetch $REPO_URL"
    if ! git -C "$DIR" merge --ff-only "origin/$BRANCH" 2>/dev/null; then
        # the published history was rewritten once (2026-11): resync clean clones to it
        [[ -z "$(git -C "$DIR" status --porcelain)" ]] \
            || die "Could not fast-forward $DIR and it has local changes. Commit or stash them and rerun."
        warn "Local history differs from $REPO_URL; resetting $DIR to origin/$BRANCH (backup branch: pre-update-backup)"
        git -C "$DIR" branch -f pre-update-backup HEAD
        git -C "$DIR" reset --hard "origin/$BRANCH"
    fi
else
    if [[ -e "$DIR" ]]; then
        bak="$DIR.bak-$(date +%Y%m%d-%H%M%S)"
        warn "$DIR exists and is not a git repo; moving it to $bak"
        mv "$DIR" "$bak"
    fi
    info "Cloning $REPO_SLUG into $DIR"
    clone
fi

info "Running installer"
exec bash "$DIR/install.sh" "$@"
