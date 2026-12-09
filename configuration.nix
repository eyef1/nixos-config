{ config, lib, pkgs, ... }:

let
  username = "benn";
  deployKey = "/root/.ssh/claw_deploy_key";

  steamix = builtins.getFlake "github:arunoruto/steamix";
  cachyAlacrittyRepo = builtins.fetchGit {
    url = "https://github.com/CachyOS/cachyos-alacritty-config.git";
    ref = "master";
  };
in
{
  imports = [
    ./hardware-configuration.nix
    steamix.nixosModules.default
  ];

  nixpkgs.config.allowUnfree = true;
  nixpkgs.overlays = [
    steamix.overlays.default
  ];

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;
  hardware.enableRedistributableFirmware = true;

  networking.hostName = "monolith";
  networking.networkmanager.enable = true;

  time.timeZone = "Europe/London";
  i18n.defaultLocale = "en_GB.UTF-8";
  console.keyMap = "uk";
  services.xserver.xkb = {
    layout = "gb";
    variant = "";
  };

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      vpl-gpu-rt
      intel-media-driver
      intel-compute-runtime
    ];
  };

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;
  services.power-profiles-daemon.enable = true;

  services.handheld-daemon = {
    enable = true;
    user = username;
  };

  steamix = {
    enable = true;
    user = username;
    desktopSession = "plasma";
  };

  services.desktopManager.plasma6.enable = true;

  users.users.${username} = {
    isNormalUser = true;
    description = "Benn";
    extraGroups = [ "networkmanager" "wheel" "video" "input" ];
    shell = pkgs.fish;
  };

#############################################################################

#Aliases

  programs.fish.enable = true;
  programs.fish.shellAliases = {
    editconfig = "sudo nano /etc/nixos/configuration.nix";
    cls = "clear";
    rebuild = ''sudo env NIXPKGS_ALLOW_UNFREE=1 NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild switch --impure'';
  };

  environment.systemPackages = with pkgs; [

########################################################################################################################################################################

# Apps
firefox
alacritty
bisq2

# other
fetch
fastfetch

# Essentials
    git
    openssh
    maliit-keyboard
    maliit-framework
    kdePackages.qtmultimedia
    mangohud
    protonup-qt
    wl-clipboard
    btop



#######################################################################################################################################################################
    (pkgs.writeShellScriptBin "claw-sync" ''
      set -euo pipefail
      export GIT_SSH_COMMAND="ssh -i ${deployKey} -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new"
      cd /etc/nixos
      sudo git fetch origin main
      sudo git reset --hard origin/main
      sudo NIXPKGS_ALLOW_UNFREE=1 NIX_CONFIG="experimental-features = nix-command flakes" nixos-rebuild switch --impure
    '')
  ];

  programs.ssh.extraConfig = ''
    Host github.com
      IdentityFile ${deployKey}
      IdentitiesOnly yes
  '';

  system.activationScripts.syncCachyAlacritty = lib.stringAfter [ "users" ] ''
    mkdir -p /home/${username}/.config/alacritty
    cp -f ${cachyAlacrittyRepo}/etc/skel/.config/alacritty/alacritty.toml /home/${username}/.config/alacritty/alacritty.toml
    chown -R ${username}:users /home/${username}/.config/alacritty
  '';

  systemd.paths.nixos-config-autopush = {
    description = "Watch /etc/nixos/configuration.nix for changes";
    wantedBy = [ "multi-user.target" ];
    pathConfig = {
      PathModified = "/etc/nixos/configuration.nix";
    };
  };

  systemd.services.nixos-config-autopush = {
    description = "Auto-commit and push NixOS config to GitHub";
    path = with pkgs; [ git openssh coreutils ];
    environment = {
      GIT_SSH_COMMAND = "ssh -i ${deployKey} -o IdentitiesOnly=yes -o StrictHostKeyChecking=accept-new";
    };
    script = ''
      cd /etc/nixos
      if [ -d .git ] && ! git diff --quiet configuration.nix; then
        git add configuration.nix
        git commit -m "Auto-update configuration.nix from Monolith ($(date -u +'%Y-%m-%d %H:%M UTC'))"
        git push origin main
      fi
    '';
    serviceConfig = {
      Type = "oneshot";
      User = "root";
    };
  };

  system.stateVersion = "26.11";
}
