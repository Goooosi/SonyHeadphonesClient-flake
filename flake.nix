{
  description = "Sony Headphones Client";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      mkOptions = lib: {
        enable = lib.mkEnableOption "Cross-platform Sony Sound Connect (formerly Headphones Connect)";

        pauseMediaOnRemove = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Pauses Media When Headphones are removed.";
        };

        mpris.enable = lib.mkEnableOption {
          type = lib.types.bool;
          default = false;
          description = "Enables the MPRIS proxy for metadata and for the pauseMediaOnRemove flag to work.";
        };
      };

      mkPackage =
        pkgs: cfg:
        let
          base = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
        in
        if cfg.pauseMediaOnRemove then
          pkgs.symlinkJoin {
            name = "${base.name}-wrapped";
            paths = [ base ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              wrapProgram $out/bin/SonyHeadphonesClient \
                --add-flags "--pause-media-on-remove"
            '';
            meta.mainProgram = "SonyHeadphonesClient";
          }
        else
          base;
    in
    {
      packages = forAllSystems (pkgs: import ./default.nix { inherit pkgs; });

      nixosModules.default =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          cfg = config.programs.SonyHeadphonesClient;
        in
        {
          options.programs.SonyHeadphonesClient = mkOptions lib;

          config = lib.mkIf cfg.enable {
            environment.systemPackages = [ (mkPackage pkgs cfg) ];
          };
        };

      homeModules.default =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          cfg = config.programs.SonyHeadphonesClient;
        in
        {
          options.programs.SonyHeadphonesClient = mkOptions lib;

          config = lib.mkIf cfg.enable {
            home.packages = [ (mkPackage pkgs cfg) ];
          };
        };
    };
}
