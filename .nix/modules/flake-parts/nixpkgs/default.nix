{ inputs, lib, config, ... }:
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
  config.perSystem =
    { system, config, ... }:
    {
      imports =
        [
          (inputs.nixpkgs.outPath + "/nixos/modules/misc/nixpkgs-flake.nix")
          nixpkgs-module
          ./config.nix
        ]
        ;

      # options.nixpkgs =
      #   {
      #     overlays =
      #       mkOption
      #         {
      #           type = types.listOf (isOrFunctionTo (isOrFunctionTo types.attrs));
      #           default = [];

      #           example =
      #             lib.literalExpression
      #               ''
      #                 [
      #                   (self: super: {
      #                     openssh = super.openssh.override {
      #                       hpnSupport = true;
      #                       kerberos = self.libkrb5;
      #                     };
      #                   })
      #                 ]
      #               ''
      #             ;

      #           description =
      #             ''
      #               List of overlays to apply to Nixpkgs. This option allows
      #               modifying the Nixpkgs package set accessed through the
      #               `pkgs` module argument.

      #               For details, see the
      #               [Overlays chapter in the Nixpkgs manual](https://nixos.org/manual/nixpkgs/stable/#chap-overlays).

      #               If the {option}`nixpkgs.pkgs` option is set, overlays
      #               specified using `nixpkgs.overlays` will be applied after
      #               the overlays that were already included in `nixpkgs.pkgs`.
      #             ''
      #             ;
      #         }
      #       ;
      #   }
      #   ;

      config.nixpkgs =
        {
          localSystem = system;
          flake.source = inputs.nixpkgs;
        }
        ;

      _module.args.pkgs = config.nixpkgs.pkgs;
    }
    ;
}