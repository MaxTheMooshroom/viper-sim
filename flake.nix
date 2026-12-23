{
  inputs =
    {
      nixpkgs.url = "github:NixOS/nixpkgs/26.11";

      flake-parts.url = "github:hercules-ci/flake-parts";
      flake-parts.inputs.nixpkgs-lib.follows = "nixpkgs";

      rust-module.url = "github:MaxTheMooshroom/flake-module-rust";
      rust-module.inputs.flake-parts.follows = "flake-parts";
    }
    ;

  outputs =
    { flake-parts, rust-module, ... }@inputs:
    flake-parts.lib.mkFlake
      { inherit inputs; }
      (
        { lib, ... }:
        {
          systems = lib.systems.flakeExposed;

          imports =
            [
              ./.nix/modules/flake-parts/nixpkgs
              ./.nix/modules/flake-parts/libviper.nix
              rust-module.flakeModule
            ]
            ;

          rust.toolchain.file = ./rust-toolchain.toml;

          perSystem =
            { self', pkgs, libviper-sim, ... }:
            {
              nixpkgs.cuda.enable = true;

              devShells.default =
                pkgs.mkShell
                  {
                    nativeBuildInputs =
                      libviper-sim.nativeBuildInputs
                    ++
                      [ self'.rust-bins ]
                      ;

                    packages =
                      with pkgs;
                      [
                        cargo-expand
                        cargo-spellcheck
                        cargo-release
                      ]
                      ;
                  }
                ;
            }
            ;
        }
      )
      ;
}