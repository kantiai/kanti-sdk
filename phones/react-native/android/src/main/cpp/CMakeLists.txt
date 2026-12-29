cmake_minimum_required(VERSION 3.22.1)
project(kanti_rn_jni C CXX)

set(CMAKE_C_STANDARD 99)
set(CMAKE_CXX_STANDARD 17)

set(KANTI_CPP_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../../../../cpp")

add_library(kanti_rn_jni SHARED
    kanti_rn_jni.cpp
    ${KANTI_CPP_DIR}/KantiTtsCore.cpp
    ${KANTI_CPP_DIR}/engine/kt.c
    ${KANTI_CPP_DIR}/engine/g2p.c
)

target_include_directories(kanti_rn_jni PRIVATE
    ${KANTI_CPP_DIR}
    ${KANTI_CPP_DIR}/engine
)

target_compile_definitions(kanti_rn_jni PRIVATE
    KT_WEIGHTS="kt_weights.h"
)

target_compile_options(kanti_rn_jni PRIVATE
    -O3
    -ffp-contract=off
    -fno-fast-math
)

target_link_options(kanti_rn_jni PRIVATE
    -Wl,-z,max-page-size=16384
    -Wl,-z,common-page-size=16384
)

target_link_libraries(kanti_rn_jni PRIVATE m)
