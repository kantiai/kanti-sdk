PKG_NAME=kanti-tts
PKG_URL=https://github.com/kantiai/KantiTTS.git
# version 1.0.1
PKG_VERSION=a292296ac02aedf9756ccb5da70fe90334abd66d
PKG_LICENSE=Apache-2.0

include $(RIOTBASE)/pkg/pkg.mk

CFLAGS += -Wno-old-style-definition -Wno-strict-prototypes -Wno-unused-parameter
# The voice is checked sample by sample, which needs strict floating point.
CFLAGS += -ffp-contract=off -fno-fast-math -fwrapv -fno-strict-aliasing

all:
	$(QQ)"$(MAKE)" -C $(PKG_SOURCE_DIR)/src -f $(CURDIR)/Makefile.kanti-tts
