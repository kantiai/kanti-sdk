package = "kanti-tts"
version = "1.0.1-1"
source = {
   url = "git+https://github.com/kantiai/kanti-sdk.git",
   tag = "v1.0.1",
}
description = {
   summary = "Kanti Tiny English text-to-speech in 254 KB, engine included",
   detailed = "Offline 24 kHz mono English text-to-speech binding for Lua, backed by the Kanti Tiny C99 engine.",
   homepage = "https://kantiai.com",
   license = "Apache-2.0",
}
dependencies = {
   "lua >= 5.1, <= 5.5",
}
build = {
   type = "builtin",
   modules = {
      kanti_tts = {
         sources = {
            "languages/lua/src/kanti_lua.c",
            "languages/c/src/kanti_lib.c",
            "engine/kt.c",
            "engine/g2p.c",
         },
         incdirs = { "languages/c/include", "engine" },
         defines = { 'KT_WEIGHTS="kt_weights.h"' },
         libraries = { "m", "pthread" },
      },
   },
   copy_directories = {},
}
