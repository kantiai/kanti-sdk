cmake_minimum_required(VERSION 3.10)
project(kanti_tts_ffi LANGUAGES C)

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)

add_library(kanti_tts_ffi SHARED
    kanti_flutter_ffi.c
    engine/kt.c
    engine/g2p.c
)

target_include_directories(kanti_tts_ffi PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}
    ${CMAKE_CURRENT_SOURCE_DIR}/engine
)

target_compile_definitions(kanti_tts_ffi PRIVATE
    KT_WEIGHTS="kt_weights.h"
    KANTI_FFI_BUILD_DLL
)

if(MSVC)
    target_compile_options(kanti_tts_ffi PRIVATE /O2 /fp:precise)
else()
    target_compile_options(kanti_tts_ffi PRIVATE
        -O3
        -ffp-contract=off
        -fno-fast-math
    )
endif()

if(ANDROID)
    target_link_options(kanti_tts_ffi PRIVATE
        -Wl,-z,max-page-size=16384
        -Wl,-z,common-page-size=16384
    )
    target_link_libraries(kanti_tts_ffi PRIVATE m)
elseif(UNIX AND NOT APPLE)
    target_link_libraries(kanti_tts_ffi PRIVATE m pthread)
endif()
