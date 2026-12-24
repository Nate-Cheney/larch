#!/bin/bash

# Description:
#   Copies the dotfiles repo's home/ tree into place. Copy, not stow:
#   ~/.config stays a real directory, so nothing generated (by larch or
#   by the user) can ever land inside a git checkout. The explicit
#   destination map also fixes the old stow flow, which symlinked
#   ~/config (no dot) - a path no application reads.
#
#   No --delete: ~/.config also holds larch-managed and generated files
#   (hypr/, waybar/, walker/, elephant/, uwsm/, systemd/user/, GTK
#   settings.ini); mirroring would destroy them. Stale dotfiles files
#   are cleaned up manually.
#
#   NOTE: larch manages ~/.config/{hypr,waybar,walker,elephant,uwsm}
#   and generates files under ~/.config/hypr and ~/.config/systemd/
#   user. The dotfiles repo must not add files under those paths - the
#   disjoint-path assumption is the only guard.
#
#   Installed to ~/.local/bin by install/chroot/bin/configure-dotfiles.sh
#   during the chroot stage.
#
# Usage:
#   git -C ~/.local/dotfiles pull && ~/.local/bin/dotfiles-sync.sh

set -euo pipefail

dotfiles_dir="$HOME/.local/dotfiles"

if [[ ! -d "${dotfiles_dir}/home" ]]; then
    echo "Error: ${dotfiles_dir}/home not found. Clone the dotfiles repo first:" >&2
    echo "  git clone https://github.com/Nate-Cheney/dotfiles.git ${dotfiles_dir}" >&2
    exit 1
fi

# home/config -> ~/.config, home/agents -> ~/.agents, home/pi -> ~/.pi
declare -A deploy_map=(
    [config]="$HOME/.config"
    [agents]="$HOME/.agents"
    [pi]="$HOME/.pi"
)

for src in "${!deploy_map[@]}"; do
    src_dir="${dotfiles_dir}/home/${src}"
    [[ -d "$src_dir" ]] || continue
    dest="${deploy_map[$src]}"
    mkdir -p "$dest"
    # Trailing slash: copy the CONTENTS of the source dir.
    # cp -a fallback for rsync-less environments; rsync is in
    # packages.txt on an actual install, so this is belt-and-suspenders.
    if command -v rsync >/dev/null 2>&1; then
        rsync -a "$src_dir/" "$dest/"
    else
        cp -a "$src_dir/." "$dest/"
    fi
done

echo "Dotfiles deployed to ~/.config, ~/.agents, ~/.pi."
