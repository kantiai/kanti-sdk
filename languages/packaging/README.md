# Package Manager Manifests

`nix/flake.nix` builds `libkanti`, `kanti-server` and `sd_kanti` with Nix on Linux and macOS, and runs the C tests:

```sh
nix build "github:kantiai/kanti-sdk?dir=languages/packaging/nix"
```

## Licence

Apache-2.0. Every package installs `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE`.
