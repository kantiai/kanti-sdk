# Package Manager Manifests

`nix/flake.nix` builds `libkanti`, `kanti-server` and `sd_kanti` with Nix on Linux and macOS, and runs the C tests:

```sh
nix build "github:kantiai/kanti-sdk?dir=languages/packaging/nix"
```

`nixpkgs/package.nix` is the file for nixpkgs itself (`pkgs/by-name/ka/kanti-tts/package.nix`).

`conan/` is the recipe for ConanCenter. Until it is there, make the package yourself:

```sh
conan create languages/packaging/conan/recipes/kanti-tts/all --version 1.0.1
```

`central.sh` turns a Maven folder into the signed bundle that Maven Central takes.

## Licence

Apache-2.0. Every package installs `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE`.
