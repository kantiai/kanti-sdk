cmake_minimum_required(VERSION 3.20)
project(kanti_tts LANGUAGES C CXX)

find_package(ament_cmake REQUIRED)
find_package(audio_common_msgs REQUIRED)
find_package(rclcpp REQUIRED)
find_package(std_msgs REQUIRED)

if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release)
endif()

# The voice. In its own repository it is in vendor/, in kanti-sdk it is in languages/.
set(KANTI ${CMAKE_CURRENT_SOURCE_DIR}/vendor)
if(NOT EXISTS ${KANTI}/engine)
  set(KANTI ${CMAKE_CURRENT_SOURCE_DIR}/../../languages)
endif()
add_library(kanti STATIC ${KANTI}/c/src/kanti_lib.c ${KANTI}/engine/kt.c ${KANTI}/engine/g2p.c)
target_include_directories(kanti PUBLIC ${KANTI}/c/include PRIVATE ${KANTI}/engine)
target_compile_definitions(kanti PRIVATE "KT_WEIGHTS=\"kt_weights.h\"")
target_compile_options(kanti PRIVATE -O3 -ffp-contract=off)
set_target_properties(kanti PROPERTIES C_STANDARD 99)
target_link_libraries(kanti PUBLIC m pthread)

add_executable(speaker src/speaker.cpp)
target_compile_features(speaker PRIVATE cxx_std_17)
target_link_libraries(speaker kanti rclcpp::rclcpp ${audio_common_msgs_TARGETS} ${std_msgs_TARGETS})

install(TARGETS speaker DESTINATION lib/${PROJECT_NAME})
install(DIRECTORY launch DESTINATION share/${PROJECT_NAME})
install(FILES ${KANTI}/NOTICE ${KANTI}/CMUDICT-LICENSE DESTINATION share/${PROJECT_NAME})

if(BUILD_TESTING)
  find_package(ament_cmake_pytest REQUIRED)
  ament_add_pytest_test(sentences test/test_sentences.py TIMEOUT 60)
endif()

ament_package()
