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
          basePkg = self.packages.${pkgs.stdenv.hostPlatform.system}.default;
          wrappedPkg = pkgs.symlinkJoin {
            name = "redmine-tui";
            paths = [ basePkg ];
            buildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              wrapProgram $out/bin/redmine-tui \
                --run '
                  if [ -r ${lib.escapeShellArg cfg.apiKeyFile} ]; then 
                    export REDMINE_API_KEY="$(tr -d "\r\n" < ${lib.escapeShellArg cfg.apiKeyFile})"; 
                  fi
                '
            '';
          };
        in
        {
          options.programs.redmine-tui = {
            enable = lib.mkEnableOption "Whether to enable redmine-tui";
            config = lib.mkOption {
              type = yamlFormat.type;
              default = { };
              description = "Config file, written to $HOME/.redmine-tui.yaml";
            };
            apiKeyFile = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Path to file containing redmine API key. Supports sops-nix";
            };
          };
          config = lib.mkIf cfg.enable {
            home.packages = [
              (if cfg.apiKeyFile != null then wrappedPkg else basePkg)
            ];
            home.file.".redmine-tui.yaml".source = lib.mkIf (cfg.config != { }) (
              yamlFormat.generate "redmine-tui.yaml" cfg.config
            );
          };
        };
    };
}
