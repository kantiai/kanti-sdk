# Kanti Tiny for Xcode Behaviors

These scripts plug into Xcode Behaviors and tell you aloud when a build or a test run passes or fails.

## Install

1. Build the command line voice:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native cli
```

2. In Xcode, open **Settings > Behaviors**.
3. Under **Build > Succeeds**, **Build > Fails**, **Testing > Succeeds** and **Testing > Fails**, turn on **Run** and choose `xcode/example/build-succeeds.sh`, or a script that calls `kanti-xcode-behavior.sh` with the event name.

## Example

```sh
XcodeProject="MyApp.xcodeproj" ./xcode/kanti-xcode-behavior.sh build-succeeds
XcodeProject="MyApp.xcodeproj" ./xcode/kanti-xcode-behavior.sh testing-fails
```

## Build from source

```sh
make -C core/native cli && ./xcode/test/proof.sh
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
