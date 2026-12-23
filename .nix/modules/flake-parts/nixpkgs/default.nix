{ inputs, lib, ... }:
let
  isOrFunctionTo = type: lib.types.either type (lib.types.functionTo type);

  extra-lib = import ./extra-lib.nix { inherit lib; };
in
{
  config.perSystem =
    { options, ... }:
    let
      nixpkgs-module =
        let
          modulepath = options.nixpkgs.flake.source + "/nixos/modules/misc/nixpkgs.nix";
          f = lib.toFunction (import modulepath);
        in
          {
            __functionArgs = lib.functionArgs f;
            __functor =
              { __functionArgs, ... }:
              args:
              extra-lib.removeAttrsByPath
                (f (builtins.intersectAttrs __functionArgs args))
                [ "options" "nixpkgs" ]
                [ "config" ]
            //
              { _file = modulepath; }
              ;
          }
        ;
    in
    {
      imports =
        [
          (inputs.nixpkgs.outPath + "/nixos/modules/misc/nixpkgs-flake.nix")
          (inputs.nixpkgs.outPath + "/nixos/modules/misc/assertions.nix")
          # nixpkgs-module
          ./config.nix
        ]
        ;

      config =
        {
          # _module.args.pkgs = config.nixpkgs.pkgs;

          # nixpkgs =
          #   {
          #     localSystem = system;
          #     flake.source = inputs.nixpkgs;
          #   }
          #   ;
        }
        ;
    }
    ;
}
