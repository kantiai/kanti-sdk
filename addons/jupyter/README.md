# Kanti Tiny for Jupyter and IPython

This package adds a `%%say` magic to Jupyter and IPython. It can also tell you when a long training or analysis cell is done.

## Install

```sh
git clone https://github.com/kantiai/kanti-sdk
cd kanti-sdk/addons
make -C core/native lib
./jupyter/build.sh
pip install ./jupyter
```

## Example

```python
%load_ext kanti_jupyter
%kanti_notify 10

%%say --save intro.wav
Training finished with validation loss 0.14.
```

## Build from source

```sh
./core/native/build-cross.sh && ./jupyter/build.sh && python3 jupyter/test/proof.py
```

## Licence

Apache-2.0. Includes `NOTICE` and `CMUDICT-LICENSE`.
