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
                  with pkgs.xorg;
                  [
                    libX11
                    libXext
                    libXi
                    libXcursor
                    libXrandr
                    libXinerama
                    libXrender
                    libXfixes
                    libXxf86vm
                    libXcomposite
                    libXdamage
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