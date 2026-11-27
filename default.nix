{ pkgs ? import <nixpkgs> { } }:
rec {
  SonyHeadphonesClient = pkgs.callPackage ./SonyHeadphonesClient.nix { };
  default = SonyHeadphonesClient;
}
