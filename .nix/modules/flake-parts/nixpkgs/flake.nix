{ inputs, lib, flake-parts-lib, ...}:
{
  options.perSystem =
    flake-parts-lib.mkPerSystemOption
      {
        options.nixpkgs.flake.source =
          lib.mkOption
            {
              type = lib.types.nullOr (lib.types.either lib.types.str lib.types.path);

              default = inputs.nixpkgs.outPath;
              defaultText = "if (using nixpkgsFlake.lib.nixosSystem) then self.outPath else null";

              example = ''fetchTarball { name = "source"; sha256 = "${lib.fakeHash}"; url = "https://github.com/nixos/nixpkgs/archive/somecommit.tar.gz"; }'';

              description = ''
                The path to the nixpkgs sources used to build the system. This is automatically set up to be
                the store path of the nixpkgs flake used to build the system if using
                `nixpkgs.lib.nixosSystem`, and is otherwise null by default.

                This can also be optionally set if the NixOS system is not built with a flake but still uses
                pinned sources: set this to the store path for the nixpkgs sources used to build the system,
                as may be obtained by `fetchTarball`, for example.

                Note: the name of the store path must be "source" due to
                <https://github.com/NixOS/nix/issues/7075>.
              '';
            }
          ;
      }
    ;
}
