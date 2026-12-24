{ inputs, lib, flake-parts-lib, ... }:
let
  inherit (lib) mkOption types;
  inherit (flake-parts-lib) mkPerSystemOption;

  extra-lib = import ./extra-lib.nix { inherit lib flake-parts-lib; };
  inherit (extra-lib) isOrFunctionTo mkPerSystemModule;

  overlay-type = isOrFunctionTo (isOrFunctionTo types.pkgs);

  pkgsType =
    lib.types.pkgs
  //
    {
      # This type is only used by itself, so let's elaborate the description a bit
      # for the purpose of documentation.
      description = "An evaluation of Nixpkgs; the top level attribute set of packages";
    }
    ;

  system-enum = types.enum lib.systems.flakeExposed;

  system-attrs =
    let
      system =
        mkOption { type = system-enum; }
        ;
    in
      types.either
        system-enum
        (types.attrTag { inherit system; })
    ;
in
  {
    imports =
      [
        ./flake.nix
        ./cuda
      ]
    ++
      (
        map
          (x: mkPerSystemModule x // { _file = ./default.nix; })
          [
            (import (inputs.nixpkgs.outPath + "/nixos/modules/misc/assertions.nix"))

            (
              lib.mkAliasOptionModule
                ["nixpkgs" "system"]
                ["nixpkgs" "localSystem" "system"]
            )
          ]
      )
      ;

    options.perSystem =
      mkPerSystemOption
        (
          { system, ... }:
          let
            config-type =
              let
                check = extra-lib.satisfiesAny [ lib.isFunction builtins.isAttrs ];
              in
                types.addCheck
                  (types.coercedTo types.attrs lib.const (types.functionTo types.attrs))
                  check
              ;
          in
            {
              options.nixpkgs =
                {
                  pkgs =
                    mkOption
                      {
                        defaultText =
                          lib.literalExpression
                            ''
                              (import config.nixpkgs.flake.source)
                                {
                                  inherit (config.nixpkgs)
                                    config
                                    overlays
                                    localSystem
                                    crossSystem
                                    ;
                                }
                            ''
                          ;
                        type = pkgsType;
                        example = lib.literalExpression "import <nixpkgs> {}";
                        description =
                          ''
                            If set, the pkgs argument to all dependent modules
                            is the value of this option, extended with
                            `nixpkgs.overlays`, if that is also set. Any other
                            options in `nixpkgs.*`, notably `config`, will be
                            ignored.

                            If unset, the pkgs argument to all other per-system
                            modules is determined as shown in the default value
                            for this option.

                            The `config`, `overlays`, `localSystem`, and
                            `crossSystem` for the nixpkgs arguments
                            (eg. `import <nixpkgs> { system = ...; ... }`)
                            come from this option's siblings.

                            This option can be used by applications like NixOps
                            to increase the performance of evaluation, or to
                            create packages that depend on a container that
                            should be built with the exact same evaluation
                            of Nixpkgs, for example. Applications like this
                            should set their default value using
                            `lib.mkDefault`, so user-provided configuration can
                            override it without using `lib`.
                          ''
                          ;
                      }
                    ;

                  overlays =
                    mkOption
                      {
                        type = types.listOf overlay-type;
                        default = [];
                        example =
                          lib.literalExpression
                            ''
                              [
                                (self: super: {
                                  openssh = super.openssh.override {
                                    hpnSupport = true;
                                    kerberos = self.libkrb5;
                                  };
                                })
                              ]
                            ''
                          ;
                        description =
                          ''
                            List of overlays to apply to Nixpkgs.
                            This option allows modifying the Nixpkgs package
                            set accessed through the `pkgs` module argument.

                            For details, see the
                            [Overlays chapter in the Nixpkgs manual](https://nixos.org/manual/nixpkgs/stable/#chap-overlays).

                            If the {option}`nixpkgs.pkgs` option is set,
                            overlays specified using `nixpkgs.overlays` will
                            be applied after the overlays that were already
                            included in `nixpkgs.pkgs`.
                          ''
                          ;
                      }
                    ;

                  config =
                    mkOption
                      {
                        type = config-type;
                        default = {};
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

                  localSystem =
                    lib.mkOption
                      {
                        type = system-attrs;
                        default = { inherit system; };
                        example = { system = "aarch64-linux"; };
                        # Make sure that the final value has all fields for sake of
                        # other modules referring to this. TODO make `lib.systems`
                        # itself use the module system.
                        apply = lib.systems.elaborate;
                        defaultText = lib.literalExpression "config.nixpkgs.system";
                        description =
                          ''
                            Specifies the platform on which nixpkgs' packages
                            should be built. When `nixpkgs.crossSystem` is unset,
                            it also specifies the platform *for* which those
                            packages should be built. If this option is unset,
                            it defaults to the platform type of the machine where
                            evaluation happens. Specifying this option is useful
                            when doing distributed multi-platform deployment, or
                            when building virtual machines. See its description in
                            the Nixpkgs manual for more details.

                            Ignored when `nixpkgs.pkgs` or `nixpkgs.hostPlatform`
                            is set.

                            ```
                            {
                              nixpkgs.system = ..;
                            }
                            ```
                            is the same as
                            ```
                            {
                              nixpkgs.localSystem.system = ..;
                            }
                            ```
                          ''
                          ;
                      }
                    ;

                  crossSystem =
                    lib.mkOption
                      {
                        type = types.nullOr system-attrs;
                        default = null;
                        apply =
                          x:
                          if    isNull x
                          then  x
                          else  lib.systems.elaborate x
                          ;
                        example = { system = "aarch64-linux"; };
                        description =
                          ''
                            Specifies the platform for which nixpkgs' packages
                            should be built. Specify this only if it is
                            different from `nixpkgs.localSystem`, the platform
                            *on* which the packages should be built. In other
                            words, specify this to cross-compile nixpkgs.
                            Otherwise it should be set as null, the default.
                            See its description in the Nixpkgs manual for more
                            details.

                            Ignored when `nixpkgs.pkgs` or `hostPlatform` is
                            set.
                          ''
                          ;
                      }
                    ;
                }
                ;
            }
        )
      ;

      config.perSystem =
        { config, options, ... }:
        let
          opt = options.nixpkgs;
          cfg = config.nixpkgs;

          mkNixpkgs = import cfg.flake.source;

          defaultPkgs =
            if    opt.crossSystem.isDefined && cfg.crossSystem != null
            then
              let
                base-system = { inherit (cfg) localSystem; };
                systemArgs =
                  if    lib.systems.equals cfg.localSystem cfg.crossSystem
                  then  base-system // { inherit (cfg) crossSystem; }
                  else  base-system
                  ;
              in
                mkNixpkgs
                  (
                    { inherit (cfg) config overlays; }
                  //
                    systemArgs
                  )
            else
              mkNixpkgs
                {
                  inherit (cfg)
                    config
                    overlays
                    localSystem
                    crossSystem
                    ;
                }
            ;

          finalPkgs =
            if    opt.pkgs.isDefined
            then  cfg.pkgs.appendOverlays cfg.overlays
            else  defaultPkgs
            ;

          # We explicitly set the default override priority, so that we
          # do not need to evaluate finalPkgs in case an override is
          # placed on `_module.args.pkgs`. After all, to determine a
          # definition priority, we need to evaluate `._type`, which is
          # somewhat costly for Nixpkgs. With an explicit priority, we
          # only evaluate the wrapper to find out that the priority is
          # lower, and then we don't need to evaluate `finalPkgs`.
          pkgsArgument =
            lib.mkOverride lib.modules.defaultOverridePriority finalPkgs
            ;
        in
          {
            config =
              {
                _module.args.pkgs = pkgsArgument;

                nixpkgs = {};
              }
              ;
          }
        ;
  }
