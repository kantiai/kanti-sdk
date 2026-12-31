# ##############################################################################
# apps/audioutils/kantitts/CMakeLists.txt
#
# SPDX-License-Identifier: Apache-2.0
#
# Licensed to the Apache Software Foundation (ASF) under one or more contributor
# license agreements.  See the NOTICE file distributed with this work for
# additional information regarding copyright ownership.  The ASF licenses this
# file to you under the Apache License, Version 2.0 (the "License"); you may not
# use this file except in compliance with the License.  You may obtain a copy of
# the License at
#
# http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS, WITHOUT
# WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.  See the
# License for the specific language governing permissions and limitations under
# the License.
#
# ##############################################################################

if(CONFIG_AUDIOUTILS_KANTITTS)

  # ############################################################################
  # Config and Fetch Kanti TTS
  # ############################################################################

  set(KANTITTS_DIR ${CMAKE_CURRENT_LIST_DIR}/kantitts)

  if(NOT EXISTS ${KANTITTS_DIR})
    FetchContent_Declare(
      kantitts_fetch
      URL https://github.com/kantiai/KantiTTS/archive/refs/tags/1.0.1.tar.gz
          SOURCE_DIR ${KANTITTS_DIR} BINARY_DIR
          ${CMAKE_BINARY_DIR}/apps/audioutils/kantitts/kantitts
      DOWNLOAD_NO_PROGRESS true
      TIMEOUT 30)

    FetchContent_GetProperties(kantitts_fetch)

    if(NOT kantitts_fetch_POPULATED)
      FetchContent_Populate(kantitts_fetch)
    endif()
  endif()

  # ############################################################################
  # Library Configuration
  # ############################################################################

  nuttx_add_library(kantitts STATIC)

  target_sources(
    kantitts PRIVATE ${KANTITTS_DIR}/src/kanti.c ${KANTITTS_DIR}/src/voice.c
                     words.c)

  target_include_directories(kantitts PUBLIC ${KANTITTS_DIR}/src)

  # The voice is checked sample for sample, which needs strict float rules

  target_compile_options(
    kantitts
    PRIVATE -ffp-contract=off
            -fno-fast-math
            -fwrapv
            -fno-strict-aliasing
            -Wno-shadow
            -Wno-undef
            -Wno-strict-prototypes)

  if(CONFIG_AUDIOUTILS_KANTITTS_SAY)
    nuttx_add_application(
      MODULE
      ${CONFIG_AUDIOUTILS_KANTITTS_SAY}
      NAME
      say
      SRCS
      say_main.c
      STACKSIZE
      ${CONFIG_AUDIOUTILS_KANTITTS_SAY_STACKSIZE}
      PRIORITY
      ${CONFIG_AUDIOUTILS_KANTITTS_SAY_PRIORITY}
      DEPENDS
      kantitts)
  endif()

endif()
