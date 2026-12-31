############################################################################
# apps/audioutils/kantitts/Makefile
#
# SPDX-License-Identifier: Apache-2.0
#
# Licensed to the Apache Software Foundation (ASF) under one or more
# contributor license agreements.  See the NOTICE file distributed with
# this work for additional information regarding copyright ownership.  The
# ASF licenses this file to you under the Apache License, Version 2.0 (the
# "License"); you may not use this file except in compliance with the
# License.  You may obtain a copy of the License at
#
#   http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS, WITHOUT
# WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.  See the
# License for the specific language governing permissions and limitations
# under the License.
#
############################################################################

include $(APPDIR)/Make.defs

KANTITTS_VERSION = 1.0.1
KANTITTS_URL     = https://github.com/kantiai/KantiTTS/archive/refs/tags
KANTITTS_TARBALL = $(KANTITTS_VERSION).tar.gz
KANTITTS_UNPACK  = kantitts

$(KANTITTS_TARBALL):
	$(Q) echo "Downloading: $(KANTITTS_TARBALL)"
	$(Q) curl -O -L $(KANTITTS_URL)/$(KANTITTS_TARBALL)

$(KANTITTS_UNPACK): $(KANTITTS_TARBALL)
	$(Q) echo "Unpacking: $(KANTITTS_TARBALL) -> $(KANTITTS_UNPACK)"
	$(Q) tar zxf $(KANTITTS_TARBALL)
	$(Q) mv KantiTTS-$(KANTITTS_VERSION) $(KANTITTS_UNPACK)

# Download and unpack tarball if no git repo found
ifeq ($(wildcard $(KANTITTS_UNPACK)/.git),)
context:: $(KANTITTS_UNPACK)

distclean::
	$(call DELDIR, $(KANTITTS_UNPACK))
	$(call DELFILE, $(KANTITTS_TARBALL))
endif

CSRCS  = kantitts/src/kanti.c
CSRCS += kantitts/src/voice.c
CSRCS += words.c

# The voice is checked sample for sample, which needs strict float rules

CFLAGS += -ffp-contract=off -fno-fast-math -fwrapv -fno-strict-aliasing
CFLAGS += -Wno-shadow -Wno-undef -Wno-strict-prototypes

ifneq ($(CONFIG_AUDIOUTILS_KANTITTS_SAY),)
MODULE    = $(CONFIG_AUDIOUTILS_KANTITTS_SAY)
PROGNAME  = say
PRIORITY  = $(CONFIG_AUDIOUTILS_KANTITTS_SAY_PRIORITY)
STACKSIZE = $(CONFIG_AUDIOUTILS_KANTITTS_SAY_STACKSIZE)
MAINSRC   = say_main.c
endif

include $(APPDIR)/Application.mk
