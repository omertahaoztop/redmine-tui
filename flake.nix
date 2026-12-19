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
    };
}
