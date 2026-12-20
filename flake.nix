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
          meta.license = pkgs.lib.licenses.gpl3Only;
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

          wrappedPkg =
            let
              secrets = {
                REDMINE_HOST = cfg.redmine.hostFile;
                REDMINE_API_KEY = cfg.redmine.apiKeyFile;
                VIKUNJA_TOKEN = cfg.vikunja.tokenFile;
                VIKUNJA_PASSWORD = cfg.vikunja.passwordFile;
              };

              activeSecrets = lib.filterAttrs (_: file: file != null) secrets;

              wrapperRunFlags = lib.concatStringsSep " " (
                lib.mapAttrsToList (envVar: file: ''
                  --run ${lib.escapeShellArg ''
                    if [ -r ${lib.escapeShellArg file} ]; then 
                      export ${envVar}="$(tr -d "\r\n" < ${lib.escapeShellArg file})"; 
                    fi
                  ''} \
                '') activeSecrets
              );
            in
            if activeSecrets == { } then
              basePkg
            else
              pkgs.symlinkJoin {
                name = "redmine-tui-wrapped";
                paths = [ basePkg ];
                buildInputs = [ pkgs.makeWrapper ];
                postBuild = ''
                  wrapProgram $out/bin/redmine-tui ${wrapperRunFlags}
                '';
              };
        in
        {
          options.programs.redmine-tui = {
            enable = lib.mkEnableOption "Whether to enable redmine-tui";

            # Generates .redmine-tui.yaml
            settings = lib.mkOption {
              type = yamlFormat.type;
              default = { };
              description = "Config file, written to $HOME/.redmine-tui.yaml";
            };

            # For sops integration
            redmine.hostFile = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Path to file containing redmine host. Supports sops-nix";
            };

            redmine.apiKeyFile = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Path to file containing redmine API key. Supports sops-nix";
            };

            vikunja.tokenFile = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Path to file containing vikunja token. Supports sops-nix";
            };
            vikunja.passwordFile = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Path to file containing vikunja password. Supports sops-nix";
            };
          };
          config =
            let
              hasAnySecretFile = lib.any (x: x != null) [
                cfg.redmine.hostFile
                cfg.redmine.apiKeyFile
                cfg.vikunja.tokenFile
                cfg.vikunja.passwordFile
              ];
            in
            lib.mkIf cfg.enable {
              home.packages = [
                (if hasAnySecretFile then wrappedPkg else basePkg)
              ];
              home.file.".redmine-tui.yaml".source = lib.mkIf (cfg.settings != { }) (
                yamlFormat.generate "redmine-tui.yaml" cfg.settings
              );
            };
        };
    };
}
