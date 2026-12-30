cmake_minimum_required(VERSION 3.16)
project(kanti VERSION 1.0.1 LANGUAGES C)

include(GNUInstallDirs)
include(CMakePackageConfigHelpers)

option(BUILD_SHARED_LIBS "Build libkanti as a shared library" ON)
option(KANTI_BUILD_TESTS "Build libkanti test suite" ON)
option(KANTI_BUILD_EXAMPLES "Build libkanti example binary" ON)

set(KANTI_ENGINE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../engine")
set(KANTI_SOURCES
    src/kanti_lib.c
    "${KANTI_ENGINE_DIR}/kt.c"
    "${KANTI_ENGINE_DIR}/g2p.c"
)

add_library(kanti ${KANTI_SOURCES})
add_library(Kanti::kanti ALIAS kanti)

set_target_properties(kanti PROPERTIES
    C_STANDARD 99
    C_STANDARD_REQUIRED ON
    C_EXTENSIONS OFF
    VERSION ${PROJECT_VERSION}
    SOVERSION 1
    C_VISIBILITY_PRESET hidden
    POSITION_INDEPENDENT_CODE ON
)

target_include_directories(kanti
    PUBLIC
        $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
        $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>
    PRIVATE
        "${KANTI_ENGINE_DIR}"
)

target_compile_definitions(kanti
    PRIVATE
        KT_WEIGHTS="kt_weights.h"
)

if(BUILD_SHARED_LIBS AND WIN32)
    target_compile_definitions(kanti PRIVATE KANTI_BUILDING_DLL INTERFACE KANTI_USE_DLL)
endif()

if(MSVC)
    target_compile_options(kanti PRIVATE /O2 /fp:precise)
else()
    target_compile_options(kanti PRIVATE -O3 -ffp-contract=off)
endif()

if(NOT WIN32)
    find_package(Threads REQUIRED)
    target_link_libraries(kanti PRIVATE Threads::Threads m)
    set(KANTI_PC_LIBS_PRIVATE "-lpthread -lm")
else()
    set(KANTI_PC_LIBS_PRIVATE "")
endif()

configure_file(cmake/kanti.pc.in "${CMAKE_CURRENT_BINARY_DIR}/kanti.pc" @ONLY)

configure_package_config_file(
    cmake/KantiConfig.cmake.in
    "${CMAKE_CURRENT_BINARY_DIR}/KantiConfig.cmake"
    INSTALL_DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/Kanti"
)

write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/KantiConfigVersion.cmake"
    VERSION ${PROJECT_VERSION}
    COMPATIBILITY SameMajorVersion
)

install(TARGETS kanti
    EXPORT KantiTargets
    RUNTIME DESTINATION "${CMAKE_INSTALL_BINDIR}"
    LIBRARY DESTINATION "${CMAKE_INSTALL_LIBDIR}"
    ARCHIVE DESTINATION "${CMAKE_INSTALL_LIBDIR}"
)
install(FILES include/kanti.h DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}")
install(FILES "${CMAKE_CURRENT_BINARY_DIR}/kanti.pc" DESTINATION "${CMAKE_INSTALL_LIBDIR}/pkgconfig")
install(EXPORT KantiTargets
    FILE KantiTargets.cmake
    NAMESPACE Kanti::
    DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/Kanti"
)
install(FILES
    "${CMAKE_CURRENT_BINARY_DIR}/KantiConfig.cmake"
    "${CMAKE_CURRENT_BINARY_DIR}/KantiConfigVersion.cmake"
    DESTINATION "${CMAKE_INSTALL_LIBDIR}/cmake/Kanti"
)
install(FILES
    "${CMAKE_CURRENT_SOURCE_DIR}/../LICENSE"
    "${CMAKE_CURRENT_SOURCE_DIR}/../NOTICE"
    "${CMAKE_CURRENT_SOURCE_DIR}/../CMUDICT-LICENSE"
    DESTINATION "${CMAKE_INSTALL_DOCDIR}"
)

if(KANTI_BUILD_EXAMPLES)
    add_executable(kanti_example example/main.c)
    target_link_libraries(kanti_example PRIVATE kanti)
endif()

if(KANTI_BUILD_TESTS)
    enable_testing()
    add_executable(kanti_test test/test_kanti.c)
    target_link_libraries(kanti_test PRIVATE kanti)
    if(NOT WIN32)
        target_link_libraries(kanti_test PRIVATE Threads::Threads)
    endif()
    add_test(NAME kanti_50_sentences COMMAND kanti_test "${CMAKE_CURRENT_SOURCE_DIR}/../test/sentences.txt" "${CMAKE_CURRENT_SOURCE_DIR}/../test/expected.txt")
endif()
