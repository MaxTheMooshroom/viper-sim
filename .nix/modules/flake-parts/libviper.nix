{ inputs, lib, ... }:
let
  inherit (lib) mkOption types;
in
  {
    config.perSystem =
      { pkgs, ... }:
      let
        viper-inputs =
          {
            build =
              with pkgs;
              [
                gcc
                cmake
                pkg-config
              ]
              ;

            libs =
              {
                x11 =
                  with pkgs;
                  [
                    libx11
                    libxext
                    libxi
                    libxcursor
                    libxrandr
                    libxinerama
                    libxrender
                    libxfixes
                    libxxf86vm
                    libxcomposite
                    libxdamage
                    libxcb
                    xorgproto
                  ]
                  ;

                misc =
                  with pkgs;
                  [
                    boost
                    glew
                    libGL
                    mesa
                    cgal
                    onetbb
                  ]
                  ;
              }
              ;

            cuda-packages =
              with pkgs.cudaPackages;
              [
                cudatoolkit
              ]
              ;
          }
          ;
      in
        {
          _module.args.libviper-sim =
            {
              nativeBuildInputs =
                with viper-inputs;
                builtins.concatLists
                  [
                    build
                    libs.x11
                    libs.misc
                    cuda-packages
                  ]
                ;
            }
            ;
        }
      ;
  }
