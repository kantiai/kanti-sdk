set(voice "${CMAKE_CURRENT_LIST_DIR}/src")
if(NOT EXISTS "${voice}/voice.c")
  set(voice "${CMAKE_CURRENT_LIST_DIR}/../arduino/KantiTTS/src")
endif()
idf_component_register(SRCS "${voice}/voice.c" "${voice}/kanti.c" "${voice}/engine/g2p.c" "${voice}/rv.S"
  INCLUDE_DIRS "${voice}" PRIV_REQUIRES freertos)
target_compile_options(${COMPONENT_LIB} PRIVATE -O2 -fwrapv -fno-strict-aliasing -fno-fast-math -ffp-contract=off -Wno-error)
target_compile_definitions(${COMPONENT_LIB} PRIVATE KT_WEIGHTS="kt_weights.h")
