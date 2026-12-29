cmake_minimum_required(VERSION 3.22.1)
project(kanti_kmp_jni C)

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)

add_library(kanti_kmp_jni SHARED
    kanti_kmp_jni.c
    engine/kt.c
    engine/g2p.c
)

target_include_directories(kanti_kmp_jni PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/engine)
target_compile_definitions(kanti_kmp_jni PRIVATE KT_WEIGHTS="kt_weights.h")
target_compile_options(kanti_kmp_jni PRIVATE -O3 -ffp-contract=off -fno-fast-math)

if(ANDROID)
    target_link_options(kanti_kmp_jni PRIVATE -Wl,-z,max-page-size=16384 -Wl,-z,common-page-size=16384)
endif()

target_link_libraries(kanti_kmp_jni PRIVATE m)
