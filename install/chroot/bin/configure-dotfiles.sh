#!/bin/bash

# Description:
#   Makes the personal dotfiles available on the new system: clones the
#   dotfiles repo (github.com/Nate-Cheney/dotfiles) and deploys its
#   home/ tree via dotfiles-sync.sh, which COPIES the files into place
#   rather than symlinking them. Copy, not stow: ~/.config stays a real
#   directory, so nothing generated (by larch or by the user) can ever
#   land inside a git checkout - and dotfiles-sync.sh's explicit
#   destination map fixes the old stow call, which symlinked ~/config
#   (no dot), a path no application reads.
#   Also installs dotfiles-sync.sh to ~/.local/bin so post-install
#   updates are one command:
#     git -C ~/.local/dotfiles pull && dotfiles-sync.sh
#   Failures are warnings, not errors: the install should finish even
#   when the repo is unreachable or its layout changes.

dotfiles_dir="$HOME/.local/dotfiles"
staged_bin="/tmp/larch-bin"

if [[ ! -d "${dotfiles_dir}/.git" ]]; then
    echo "Cloning dotfiles..."
    if ! git clone --depth 1 https://github.com/Nate-Cheney/dotfiles.git "$dotfiles_dir"; then
        echo "Warning: could not clone the dotfiles repo; skipping." >&2
        exit 0
    fi
else
    echo "Dotfiles already cloned."
fi

if [[ ! -d "${dotfiles_dir}/home" ]]; then
    echo "Warning: ${dotfiles_dir}/home missing; nothing to deploy." >&2
    exit 0
fi

# Install the runtime deploy helper (staged by chroot/main.sh, like
# hypr-profile.sh) so it is available for post-install updates.
sync_script="$HOME/.local/bin/dotfiles-sync.sh"
if [[ -f "${staged_bin}/dotfiles-sync.sh" ]]; then
    mkdir -p "$HOME/.local/bin"
    cp "${staged_bin}/dotfiles-sync.sh" "$sync_script"
    chmod +x "$sync_script"
else
    echo "Warning: dotfiles-sync.sh not staged; deployment skipped." >&2
    exit 0
fi

echo "Deploying dotfiles..."
if ! "$sync_script"; then
    echo "Warning: dotfiles deployment failed; some configs may be missing." >&2
fi
