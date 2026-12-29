cmake_minimum_required(VERSION 3.22.1)
project(kanti_tts C)

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)

add_library(kanti_tts SHARED
    kanti_jni.c
    engine/kt.c
    engine/g2p.c
)

target_include_directories(kanti_tts PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/engine
)

target_compile_definitions(kanti_tts PRIVATE
    KT_WEIGHTS="kt_weights.h"
)

# Strict IEEE 754 behavior: no FP contraction, no fast-math.
target_compile_options(kanti_tts PRIVATE
    -O3
    -ffp-contract=off
    -fno-fast-math
    -fvisibility=hidden
)

# 16 KB ELF LOAD segment alignment for Android 15+ devices.
target_link_options(kanti_tts PRIVATE
    -Wl,-z,max-page-size=16384
    -Wl,-z,common-page-size=16384
)

target_link_libraries(kanti_tts PRIVATE m)
