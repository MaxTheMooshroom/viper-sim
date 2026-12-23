{ lib, config, ... }:
let
  inherit (lib) mkOption types;

  isOrFunctionTo = type: lib.types.either type (lib.types.functionTo type);

  booleanConfig =
    let base = mkOption { type = types.boolByOr; default = false; }; in
    description:
    base // { inherit description; }
    ;

  config-type =
    let
      swap = x: f: f x;
      turn = f: g: x: f (g x);

      satisfiesAny = predicates: item: builtins.any (swap item) predicates;

      submodule =
        lib.submodule
          (import (config.nixpkgs.flake.source + "/pkgs/top-level/config.nix"))
        ;
      check = satisfiesAny [ lib.isFunction submodule.check ];
    in
      (isOrFunctionTo submodule)
    //
      {
        inherit check;

        merge =
          loc:
          turn
            (submodule.merge loc)
            (map (x: x // { value = lib.toFunction x.value; }))
          ;
      }
    ;
in
  {
    options.nixpkgs =
      {
        config =
          mkOption
            {
              type = config-type;
              description =
                ''
                  Global configuration for Nixpkgs. The complete list of
                  [Nixpkgs configuration options](https://nixos.org/manual/nixpkgs/unstable/#sec-config-options-reference)
                  is in the
                  [Nixpkgs manual section on global configuration](https://nixos.org/manual/nixpkgs/unstable/#chap-packageconfig).

                  Ignored when `nixpkgs.pkgs` is set.
                ''
                ;
            }
          ;
      }
      ;
  }