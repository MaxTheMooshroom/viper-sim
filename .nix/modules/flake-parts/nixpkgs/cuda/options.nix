{ lib, flake-parts-lib, ... }:
let
  inherit (lib) mkOption types;

  cudaCapability = lib.types.strMatching "^\d+\.\d+$";
in
  {
    options.perSystem =
      flake-parts-lib.mkPerSystemOption
        {
          options.nixpkgs.cuda =
            {
              enable = lib.mkEnableOption "nixpkgs cuda-support";

              capabilities =
                mkOption
                  {
                    type = types.nullOr (types.listOf cudaCapability);
                    default = null;
                    description =
                      ''
                        Specifies a list of CUDA capabilities. Packages may use this
                        option to control device code generation to take advantage
                        of architecture-specific functionality, speed up compile
                        times by producing less device code, or slim package
                        closures. For example, you can build for Ada Lovelace GPUs
                        with `cudaCapabilities = [ "8.9" ];`. If `cudaCapabilities`
                        is not provided, the default value is calculated per-package
                        set, derived from a list of GPUs supported by that CUDA
                        version. Please consult
                        [supported GPUs](https://en.wikipedia.org/wiki/CUDA#GPUs_supported)
                        for specific cards. Library maintainers should consult
                        [NVCC Docs](https://docs.nvidia.com/cuda/cuda-compiler-driver-nvcc/)
                        and its release notes.

                        ::: {.caution}
                        Certain CUDA capabilities are not targeted by default,
                        including capabilities belonging to the Jetson family of
                        devices (e.g. `8.7`, which corresponds to the Jetson Orin) or
                        non-baseline feature-sets (e.g. `9.0a`, which corresponds to
                        the Hopper exclusive feature set). If you need to target
                        these capabilities, you must explicitly set
                        `cudaCapabilities` to include them.
                        :::
                      ''
                      ;
                  }
                ;

              forwardCompat =
                mkOption
                  {
                    type = types.bool;
                    defaultText = "nixpkgs.cuda.enable";
                    default = true;
                  }
                ;
            }
            ;
        }
      ;
  }
