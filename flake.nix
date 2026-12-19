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
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
    in
    {
      packages.${system}.default = pkgs.buildGoModule {
        pname = "redmine-tui";
        version = "git";

        src = redmine-tui-src;
        vendorHash = "sha256-mhr9KLhy6uGUGGBl7raM/in/cZLONLtrPY8IoJFkbXo=";
      };
    };
}
