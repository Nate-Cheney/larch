#!/bin/bash

# Description:
#   Shell and git configuration for the user. Run as the target user by
#   chroot/main.sh. The old setup did all of this as root during the
#   package stage, i.e. it wrote root's ~/.gitconfig and /root/.bashrc:
#     - git identity and defaults
#     - starship prompt init in ~/.bashrc
#     - a devpod alias (the AUR package only installs devpod-cli)

echo "Configuring git..."
git config --global user.name "Nate Cheney"
git config --global user.email "natecheney@proton.me"
git config --global core.editor nvim
git config --global help.autocorrect 1
git config --global pull.rebase false

echo "Configuring ${HOME}/.bashrc..."
if ! grep -q 'starship init bash' "$HOME/.bashrc" 2>/dev/null; then
    echo 'eval "$(starship init bash)"' >> "$HOME/.bashrc"
fi

if ! grep -q "alias devpod='devpod-cli'" "$HOME/.bashrc" 2>/dev/null; then
    echo "alias devpod='devpod-cli'" >> "$HOME/.bashrc"
fi
