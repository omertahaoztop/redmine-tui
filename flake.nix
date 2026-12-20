{
  description = "redmine-tui flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    redmine-tui-src = {
      url = "github:omertahaoztop/redmine-tui/main";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      redmine-tui-src,
    }:
    let
      supportedSystems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems =
        f: nixpkgs.lib.genAttrs supportedSystems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: {
        default = pkgs.buildGoModule {
          pname = "redmine-tui";
          version = redmine-tui-src.shortRev or "main";

          src = redmine-tui-src;
          vendorHash = "sha256-mhr9KLhy6uGUGGBl7raM/in/cZLONLtrPY8IoJFkbXo=";
        };
      });

      homeManagerModule =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          cfg = config.programs.redmine-tui;
          yamlFormat = pkgs.formats.yaml { };
        in
        {
          options.programs.redmine-tui = {
            enable = lib.mkEnableOption "Whether to enable redmine-tui";
            config = lib.mkOption {
              type = yamlFormat.type;
              default = { };
              description = "Config file, written to $HOME/.redmine-tui.yaml";
            };
          };
          config = lib.mkIf cfg.enable {
            home.packages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.default ];
            home.file.".redmine-tui.yaml".source = lib.mkIf (cfg.config != { }) (
              yamlFormat.generate "redmine-tui.yaml" cfg.config
            );
          };
        };
    };
}
