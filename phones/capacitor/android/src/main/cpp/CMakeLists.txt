cmake_minimum_required(VERSION 3.22.1)
project(kanti_cap_jni C)

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)

set(KANTI_ENGINE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../../../ios/Sources/CKantiCap/engine")

add_library(kanti_cap_jni SHARED
    kanti_cap_jni.c
    ${KANTI_ENGINE_DIR}/kt.c
    ${KANTI_ENGINE_DIR}/g2p.c
)

target_include_directories(kanti_cap_jni PRIVATE ${KANTI_ENGINE_DIR})
target_compile_definitions(kanti_cap_jni PRIVATE KT_WEIGHTS="kt_weights.h")
target_compile_options(kanti_cap_jni PRIVATE -O3 -ffp-contract=off -fno-fast-math)
target_link_options(kanti_cap_jni PRIVATE -Wl,-z,max-page-size=16384 -Wl,-z,common-page-size=16384)
target_link_libraries(kanti_cap_jni PRIVATE m)
