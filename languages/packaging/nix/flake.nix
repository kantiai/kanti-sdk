{
  description = "Kanti Tiny English text to speech in 251 KB, engine included";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in {
      packages = forAllSystems (pkgs: rec {
        libkanti = pkgs.stdenv.mkDerivation {
          pname = "libkanti";
          version = "1.0.2";
          src = ../..;

          buildPhase = ''
            make -C c all PREFIX=$out
            make -C server all
            make -C speech-dispatcher all
          '';

          doCheck = true;
          checkPhase = ''
            make -C c test
          '';

          installPhase = ''
            make -C c install PREFIX=$out
            mkdir -p $out/bin $out/lib/speech-dispatcher-modules $out/etc/speech-dispatcher/modules
            cp server/kanti-server $out/bin/kanti-server
            cp speech-dispatcher/sd_kanti $out/lib/speech-dispatcher-modules/sd_kanti
            cp speech-dispatcher/kanti.conf $out/etc/speech-dispatcher/modules/kanti.conf
          '';

          meta = with pkgs.lib; {
            description = "Kanti Tiny English text to speech in 251 KB, engine included";
            homepage = "https://kantiai.com";
            license = licenses.asl20;
            platforms = platforms.unix;
          };
        };
        default = libkanti;
      });
    };
}
