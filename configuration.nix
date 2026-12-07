sudo tee /etc/nixos/configuration.nix << 'EOF'
{ config, lib, pkgs, ... }:

{
  imports = [
    <nixos-wsl/modules>
  ];

  wsl.enable = true;
  wsl.defaultUser = "nixos";

  environment.systemPackages = with pkgs; [
    librewolf
  ];

  system.stateVersion = "26.11";
}
EOF
