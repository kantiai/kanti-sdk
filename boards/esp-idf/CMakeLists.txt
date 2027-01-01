set(voice "${CMAKE_CURRENT_LIST_DIR}/src")
if(NOT EXISTS "${voice}/voice.c")
  set(voice "${CMAKE_CURRENT_LIST_DIR}/../arduino/KantiTTS/src")
endif()
idf_component_register(SRCS "${voice}/voice.c" "${voice}/kanti.c" "${voice}/dual.c" "${voice}/engine/g2p.c" "${voice}/rv.S"
  INCLUDE_DIRS "${voice}" PRIV_REQUIRES freertos)
target_compile_options(${COMPONENT_LIB} PRIVATE -O2 -fwrapv -fno-strict-aliasing -fno-fast-math -ffp-contract=off -Wno-error)
target_compile_definitions(${COMPONENT_LIB} PRIVATE KT_WEIGHTS="kt_weights.h")
set_source_files_properties("${voice}/engine/g2p.c" PROPERTIES COMPILE_OPTIONS "-Os")

# The vector units. Plain C and the vector code give the same samples.
if(CONFIG_IDF_TARGET_ESP32S3)
  target_compile_definitions(${COMPONENT_LIB} PRIVATE KT_PIE)
elseif(CONFIG_IDF_TARGET_ESP32P4)
  target_compile_definitions(${COMPONENT_LIB} PRIVATE KT_PIE_P4)
  # Unpacked weights take about 610 KB of PSRAM and pay off only with the larger L2 cache.
  # Do not use this on ESP32-S3: its PSRAM is too slow for it.
  if(CONFIG_SPIRAM_ALLOW_BSS_SEG_EXTERNAL_MEMORY AND (CONFIG_CACHE_L2_CACHE_256KB OR CONFIG_CACHE_L2_CACHE_512KB))
    target_compile_definitions(${COMPONENT_LIB} PRIVATE KT_PSRAM_UNPACK KT_RAM_ATTR=EXT_RAM_BSS_ATTR)
    set_source_files_properties("${voice}/voice.c" PROPERTIES COMPILE_OPTIONS "-include;esp_attr.h")
  endif()
endif()
if(CONFIG_KANTI_TWO_CORES)
  target_compile_definitions(${COMPONENT_LIB} PRIVATE KT_DUAL)
endif()
