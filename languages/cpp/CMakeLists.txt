cmake_minimum_required(VERSION 3.16)
project(kanti_cpp VERSION 1.0.2 LANGUAGES CXX)

add_library(kanti_cpp INTERFACE)
add_library(Kanti::cpp ALIAS kanti_cpp)
target_compile_features(kanti_cpp INTERFACE cxx_std_17)
target_include_directories(kanti_cpp INTERFACE
    $<BUILD_INTERFACE:${CMAKE_CURRENT_SOURCE_DIR}/include>
    $<INSTALL_INTERFACE:include>
)

if(NOT TARGET Kanti::kanti)
    find_package(Kanti REQUIRED)
endif()
target_link_libraries(kanti_cpp INTERFACE Kanti::kanti)
