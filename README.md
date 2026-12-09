
### Install command:

curl -fsSL https://raw.githubusercontent.com/eyef1/nixos-config/main/configuration.nix | sudo tee /etc/nixos/configuration.nix >/dev/null && \
sudo NIXPKGS_ALLOW_UNFREE=1 NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild switch --impure && \
sudo mkdir -p /root/.ssh && \
sudo ssh-keygen -t ed25519 -f /root/.ssh/claw_deploy_key -N "" && \
cd /etc/nixos && \
sudo git init -b main && \
printf "hardware-configuration.nix\n" | sudo tee /etc/nixos/.gitignore >/dev/null && \
sudo git config user.name "NixOS AutoPush" && \
sudo git config user.email "autopush@nixos.local" && \
sudo git remote add origin git@github.com:eyef1/nixos-config.git && \
sudo GIT_SSH_COMMAND="ssh -i /root/.ssh/claw_deploy_key -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new" git fetch origin main && \
sudo git reset --mixed origin/main && \
sudo systemctl enable --now nixos-config-autopush.path && \
echo "=== ADD THIS DEPLOY KEY TO GITHUB (WITH WRITE ACCESS) ===" && \
sudo cat /root/.ssh/claw_deploy_key.pub
sudo ssh -i /root/.ssh/claw_deploy_key -o IdentitiesOnly=yes -T git@github.com && sudo git -C /etc/nixos status
