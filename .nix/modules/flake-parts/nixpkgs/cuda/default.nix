{ lib, flake-parts-lib, ... }:
{
  imports = [ ./options.nix ];

  options.perSystem =
    flake-parts-lib.mkPerSystemOption
      (
        { config, ... }:
        let
          cfg = config.nixpkgs.cuda;

          hasCapabilities = !builtins.elem cfg.capabilities [null []];
        in
        {
          config =
            lib.mkIf
              cfg.enable
              {
                assertions =
                  [
                    # {
                    #   assertion = !builtins.elem cuda.capabilities [null []];
                    #   message = "cannot enable cuda without at least one specified capability";
                    # }
                  ]
                  ;

                nixpkgs.config =
                  { pkgs, ... }:
                  {
                    allowUnfreePredicate = pkgs._cuda.lib.allowUnfreeCudaPredicate;
                    cudaForwardCompat = cfg.forwardCompat;
                    cudaSupport = true;
                  }
                //
                  (
                    lib.optionalAttrs
                      hasCapabilities
                      { cudaCapabilities = cfg.capabilities; }
                  )
                  ;
              }
            ;
        }
      )
    ;
}
