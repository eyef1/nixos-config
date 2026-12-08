
{ config, lib, pkgs, ... }:

{
  imports = [
    <nixos-wsl/modules>
  ];

  wsl.enable = true;
  wsl.defaultUser = "nixos";

  environment.systemPackages = with pkgs; [
    # Main Apps
    firefox
    unzip
    #dolphin - doesnt work
    bisq2
    alacritty

    #other things
    git
    openssh
    kitty
    curl
    fish
    
  ];

  system.stateVersion = "26.11";
}

