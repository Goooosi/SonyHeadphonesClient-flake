# SonyHeadphonesClient
This is my personal nix flake for [Mos9527's SonyHeadphonesClient](https://github.com/mos9527/SonyHeadphonesClient) 
# Installation
> [!WARNING]  
> This only works on x86_64 as I do not have any other devices to test a build on.
1. Add the input to `flake.nix`
```nix
inputs = {
  SonyHeadphonesClient.url = "github:Goooosi/SonyHeadphonesClient-flake";
};
```
2. Enable it and add the flags you want and enable bluetooth
```nix
{ inputs, ... }:
{
  # or use inputs.SonyHeadphonesClient.nixosModules.default 
  imports = [ inputs.SonyHeadphonesClient.homeModules.default ];

  programs.SonyHeadphonesClient = {
    enable = true;
    pauseMediaOnRemove = false;
    mpris.enable = false;
  };
  # MPRIS enables the MPRIS-Proxy option for metadata
  # and to make the pauseMediaOnRemove feature work
  hardware.bluetooth.enable = true;
}
```
