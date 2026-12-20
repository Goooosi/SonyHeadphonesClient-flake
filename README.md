# SonyHeadphonesClient
This is my personal nix flake for [Mos9527's SonyHeadphonesClient](https://github.com/mos9527/SonyHeadphonesClient) 
# Installation
> [!WARNING]  
> This only works on x86_64 as I do not have any other devices to test a build on.
1. Add the input to `flake.nix`
```nix
inputs = {
  sony-headphones-client.url = "github:Goooosi/SonyHeadphonesClient-flake";
};
```
2. Add the package to you either home packages or system packages and enable bluetooth
```nix
{ inputs, ... }:
{
  environment.systemPackages = [
    inputs.sony-headphones-client.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  home.packages = [
    inputs.sony-headphones-client.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
  
  hardware.bluetooth.enable = true;
  # enable the mpris-proxy for metadata and for the --pause-media-on-remove flag
  services.mpris-proxy.enable = true;
}
```
