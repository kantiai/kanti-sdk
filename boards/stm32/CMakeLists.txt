add_library(kanti_tts STATIC
    ${CMAKE_CURRENT_LIST_DIR}/src/kanti.c
    ${CMAKE_CURRENT_LIST_DIR}/src/voice.c
    ${CMAKE_CURRENT_LIST_DIR}/src/engine/g2p.c)
target_include_directories(kanti_tts PUBLIC ${CMAKE_CURRENT_LIST_DIR}/src)
target_compile_options(kanti_tts PRIVATE -fno-fast-math -ffp-contract=off -fno-strict-aliasing -fwrapv)
target_compile_definitions(kanti_tts PRIVATE KT_WEIGHTS="kt_weights.h")
if(TARGET stm32cubemx)
  target_link_libraries(kanti_tts PUBLIC stm32cubemx)
endif()
