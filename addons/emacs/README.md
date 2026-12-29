# Kanti Tiny for Emacs

This Emacs package reads regions and Flymake diagnostics aloud and tells you when a long `M-x compile` is done. The voice runs on your computer and needs no API key.

## Install

Build the command line voice and put it on your `PATH`:

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native cli
sudo install core/native/build/kanti-tts /usr/local/bin/
```

Then add the package to your init file:

```elisp
(add-to-list 'load-path "/path/to/kanti-sdk/addons/emacs")
(require 'kanti-tts)
(kanti-compilation-notify-mode 1)
```

## Example

```elisp
(require 'kanti-tts)
(global-set-key (kbd "C-c k r") #'kanti-read-region)
(global-set-key (kbd "C-c k e") #'kanti-read-error)
(global-set-key (kbd "C-c k x") #'kanti-stop)
(kanti-speak "Compilation finished with zero errors.")
```

## Build from source

```sh
make -C core/native all && ./emacs/test/proof.sh
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
