# Kernel UAPI headers for building the HALs. This is not a kernel source tree:
# the shipped kernel is the stock prebuilt. lineage's generated_kernel_includes
# calls "make -C <this dir> O=<out> ARCH=<arch> headers_install".
# Sources: OnePlus's published Nord CE6 trees (see docs/prado.xml).

VERSION = 6
PATCHLEVEL = 1

PRADO_TOP := $(abspath $(dir $(lastword $(MAKEFILE_LIST)))../../../..)
PRADO_KSRC := $(PRADO_TOP)/kernel/oneplus/sm7635
PRADO_MODSRC := $(PRADO_TOP)/kernel/oneplus/sm7635-modules/vendor/qcom/opensource

.PHONY: headers_install
headers_install:
	+$(MAKE) -C $(PRADO_KSRC) O=$(O) headers_install
	sh $(PRADO_TOP)/device/oneplus/prado/kernel-headers/techpack.sh $(PRADO_KSRC) $(PRADO_MODSRC) $(O)
