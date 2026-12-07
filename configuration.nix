{ config, pkgs, lib, ... }:

let
  username = "benn";

  # Pull Steamix directly from GitHub without needing a separate flake.nix
  steamix = builtins.getFlake "github:arunoruto/steamix";
in
{
  imports = [
    ./hardware-configuration.nix
    steamix.nixosModules.default
  ];

  nixpkgs.overlays = [ steamix.overlays.default ];
  nixpkgs.config.allowUnfree = true;

  # --- Boot & Intel Lunar Lake (Core Ultra 7 258V / Arc 140V) ---
  boot = {
    loader.systemd-boot.enable = true;
    loader.efi.canTouchEfiVariables = true;
    # Mainline kernel 7.3+ includes MSI Claw gamepad driver & Lunar Lake support
    kernelPackages = pkgs.linuxPackages_latest;
    kernelParams = [
      "quiet"
      "splash"
    ];
  };

  hardware = {
    enableRedistributableFirmware = true;
    graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
        intel-media-driver
        vpl-gpu-rt
        intel-compute-runtime
      ];
    };
    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
  };

  # --- Networking & UK Locale ---
  networking = {
    hostName = "msi-claw";
    networkmanager.enable = true;
  };
  time.timeZone = "Europe/London";
  i18n.defaultLocale = "en_GB.UTF-8";
  console.keyMap = "uk";

  # --- Audio (PipeWire) ---
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # --- Gaming Mode (Steamix) & Handheld Daemon ---
  steamix = {
    enable = true;
    user = username;
    desktopSession = "plasma";
    decky-loader = {
      enable = true;
      plugins = with pkgs.deckyPlugins; [
        simple-decky-tdp
      ];
    };
  };

  services.handheld-daemon = {
    enable = true;
    user = username;
  };

  # --- Desktop Environment (KDE Plasma 6) ---
  services.desktopManager.plasma6.enable = true;
  services.xserver.xkb.layout = "gb";

  # --- User & Shell ---
  users.users.${username} = {
    isNormalUser = true;
    description = "Benn";
    extraGroups = [ "networkmanager" "wheel" "video" "audio" ];
    shell = pkgs.fish;
  };
  programs.fish.enable = true;

  # --- System Packages & One-Command Git Pull/Rebuild ---
  environment.systemPackages = with pkgs; [
    git
    openssh
    vim
    kitty
    kdePackages.maliit-keyboard
    kdePackages.maliit-framework
    (pkgs.writeShellScriptBin "claw-sync" ''
      set -euo pipefail
      cd /etc/nixos
      sudo git fetch origin main
      sudo git reset --hard origin/main
      sudo NIXPKGS_ALLOW_UNFREE=1 nixos-rebuild switch --impure
    '')
  ];

  # --- Automatic GitHub Backup on Local Config Changes ---
  systemd.paths.nixos-config-sync = {
    description = "Watch /etc/nixos/configuration.nix for changes";
    wantedBy = [ "multi-user.target" ];
    pathConfig = {
      PathModified = "/etc/nixos/configuration.nix";
      Unit = "nixos-config-sync.service";
    };
  };

  systemd.services.nixos-config-sync = {
    description = "Commit and push /etc/nixos/configuration.nix to GitHub";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    path = [ pkgs.git pkgs.openssh ];
    serviceConfig = {
      Type = "oneshot";
      WorkingDirectory = "/etc/nixos";
      ExecStart = "${pkgs.writeShellScript "sync-nixos-conf" ''
        set -euo pipefail
        if [ -d .git ] && ! git diff --quiet -- configuration.nix; then
          git add configuration.nix
          git commit -m "Auto-sync configuration.nix ($(date -Iseconds))"
          git push origin main
        fi
      ''}";
    };
  };

  # Allow getFlake evaluation cleanly
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  system.stateVersion = "25.05";
}