{ lib, ... }:
let
  inherit (lib) mkOption types;
in
  {
    config.perSystem =
      { config, ... }:
      let
        nixpkgs = config.nixpkgs.flake.source;
        _cuda = import (nixpkgs + "/pkgs/development/cuda-modules/_cuda");
      in
        {
          imports =
            [
              {
                _file = ./cuda.nix;
                options.nixpkgs.cuda.enable = lib.mkEnableOption "nixpkgs cuda-support";
              }
            ]
            ;

          config =
            lib.mkIf
              config.nixpkgs.cuda.enable
              {
                nixpkgs.config =
                  { pkgs, ... }:
                  {
                    allowUnfreePredicate = 
                  }
                  ;
              }
            ;
        }
      ;
  }
