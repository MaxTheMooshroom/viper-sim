{ inputs, lib, ... }:
let
  isOrFunctionTo = type: lib.types.either type (lib.types.functionTo type);

  #? removeAttrByPath :: Set -> [ String ] -> Set;
  removeAttrByPath =
    let
      build-op =
        acc: name:
        {
          inherit name;
          value = builtins.getAttr name acc.value;
          prev = acc;
        }
        ;

      merge-op =
        root:
        { prev, name, value }:
        if    prev == root
        then  prev // { ${name} = value; }
        else
          merge-op
            root
            (prev // { value = prev.value // { ${name} = value; }; })
        ;
    in
      set: path:
      let
        len = builtins.length path;
        head = builtins.head path;

        cases =
          {
            "0" = set;
            "1" = removeAttrs set path;
            "2" = set // { ${head} = builtins.removeAttrs set.${head} (builtins.tail path); };
          }
          ;

        fallback =
          let
            init = lib.init path;
            name = builtins.head init;
            last = builtins.foldl' build-op { inherit name; prev = set; value = builtins.getAttr name set; } (builtins.tail init);
          in
            merge-op set (last // { value = (removeAttrs last.value [(lib.last path)]); })
          ;
      in
        cases.${toString len} or fallback
    ;
in
{
  config.perSystem =
    { system, config, ... }:
    let
      nixpkgs-module =
        let
          modulepath = config.nixpkgs.flake.source + "/nixos/modules/misc/nixpkgs.nix";
          f = lib.toFunction (import modulepath);
        in
          {
            __functionArgs = lib.functionArgs f;
            __functor =
              { __functionArgs, ... }:
              args:
              removeAttrByPath
                (f (builtins.intersectAttrs __functionArgs args))
                [ "options" "nixpkgs" "config" ]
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
          nixpkgs-module
          ./config.nix
        ]
        ;

      config =
        {
          _module.args.pkgs = config.nixpkgs.pkgs;

          nixpkgs =
            {
              localSystem = system;
              flake.source = inputs.nixpkgs;
            }
            ;
        }
        ;
    }
    ;
}