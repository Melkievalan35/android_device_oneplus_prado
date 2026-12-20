#!/usr/bin/env -S PYTHONPATH=../../../tools/extract-utils python3
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#

import json
import os

from extract_utils.fixups_blob import (
    blob_fixup,
    blob_fixups_user_type,
)
from extract_utils.fixups_lib import (
    lib_fixup_remove,
    lib_fixups,
    lib_fixups_user_type,
)
from extract_utils.main import (
    ExtractUtils,
    ExtractUtilsModule,
)

# Soong namespaces the generated vendor modules may link against: the
# Qualcomm source HALs and interfaces (same list as the official LineageOS
# volcano tree, Fairphone FP6).
namespace_imports = [
    'device/oneplus/prado',
    'hardware/qcom-caf/sm8650',
    'hardware/qcom-caf/wlan',
    'vendor/qcom/opensource/commonsys/display',
    'vendor/qcom/opensource/commonsys-intf/display',
    'vendor/qcom/opensource/dataservices',
]

# Some stock libraries ship in more than one partition (e.g. system_ext and
# vendor). The vendor (or highest-priority) copy keeps the plain module name;
# the others carry MODULE_SUFFIX=_<partition> in proprietary-files.txt.
# duplicate-libs.json maps lib -> {partition: suffixed module}, so a blob
# links against the copy in its own partition.
with open(
    os.path.join(os.path.dirname(os.path.realpath(__file__)), 'duplicate-libs.json')
) as f:
    DUPLICATE_LIBS: dict[str, dict[str, str]] = json.load(f)


def lib_fixup_same_partition(lib: str, partition: str, *args, **kwargs):
    return DUPLICATE_LIBS.get(lib, {}).get(partition)


lib_fixups: lib_fixups_user_type = {
    **lib_fixups,
    tuple(DUPLICATE_LIBS): lib_fixup_same_partition,
    # Build-metadata only: libmdnssd is not visible outside external/mdnsresponder.
    # The stock libmiracastsystem still loads /system/lib64/libmdnssd.so at runtime
    # (installed via device.mk).
    'libmdnssd': lib_fixup_remove,
}

blob_fixups: blob_fixups_user_type = {
    # Stock gets graphics.common-V4-ndk from the Android 14 VNDK APEX, which this
    # build does not ship. The interface only defines types and V7 is a superset,
    # so link the one V4 user against the V7 library that libui/libgralloctypes use.
    'odm/lib64/libAlgoProcess.so': blob_fixup().replace_needed(
        'android.hardware.graphics.common-V4-ndk.so',
        'android.hardware.graphics.common-V7-ndk.so',
    ),
    # Same for the system side: Lineage's libaudiofoundation uses the V5 audio
    # types (a superset of V2) and the build allows only one version per module.
    'system_ext/lib64/libmiracastsystem.so': blob_fixup().replace_needed(
        'android.media.audio.common.types-V2-cpp.so',
        'android.media.audio.common.types-V5-cpp.so',
    ),
}  # fmt: skip

module = ExtractUtilsModule(
    'prado',
    'oneplus',
    blob_fixups=blob_fixups,
    lib_fixups=lib_fixups,
    namespace_imports=namespace_imports,
)

if __name__ == '__main__':
    utils = ExtractUtils.device(module)
    utils.run()
