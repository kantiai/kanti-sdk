# kanti-tts for PHP (FFI)

This package binds `libkanti` through PHP's FFI extension and needs PHP 8.1 or later. The library holds the engine and the voice in 254 KB.

## Install

Clone the repository next to your project, build `libkanti`, and add the folder to Composer as a path repository:

```sh
git clone https://github.com/kantiai/kanti-sdk ../kanti-sdk
make -C ../kanti-sdk/languages/c
composer config repositories.kanti path ../kanti-sdk/languages/php
composer require "kantiai/kanti-tts:@dev"
```

Pass the path of the library to the constructor. On Linux it is `libkanti.so`.

## Example

```php
<?php
require 'vendor/autoload.php';

use Kanti\Tts\Kanti;

$kanti = new Kanti('../kanti-sdk/languages/c/build/libkanti.dylib');
$kanti->wavToFile('Your coffee is ready.', 'kanti.wav');
```

## Build from source and test

```sh
make -C languages/c
php -d ffi.enable=true languages/php/test/test_kanti.php languages/c/build/libkanti.dylib languages/test/sentences.txt languages/test/expected.txt
```

## Licence

Apache-2.0. Keep `LICENSE`, `NOTICE`, and `CMUDICT-LICENSE` with every distribution.
