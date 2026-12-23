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
    lib_fixups,
    lib_fixups_user_type,
)
from extract_utils.main import (
    ExtractUtils,
    ExtractUtilsModule,
)
from init_rc import remove_services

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
}

def drop_services(*names):
    """Remove the named init services, the start/stop lines that name them and
    any action left without commands."""

    def impl(ctx, file, file_path, *args, **kwargs):
        with open(file_path, encoding='utf-8', errors='replace') as f:
            lines = f.read().replace('\r\n', '\n').split('\n')
        with open(file_path, 'w', encoding='utf-8') as f:
            f.write(remove_services(lines, names))

    return blob_fixup().call(impl)


blob_fixups: blob_fixups_user_type = {
    # Stock gets graphics.common-V4-ndk from the Android 14 VNDK APEX, which this
    # build does not ship. The interface only defines types and V7 is a superset,
    # so link the one V4 user against the V7 library that libui/libgralloctypes use.
    'odm/lib64/libAlgoProcess.so': blob_fixup().replace_needed(
        'android.hardware.graphics.common-V4-ndk.so',
        'android.hardware.graphics.common-V7-ndk.so',
    ),
    # Same for the system side: the build allows only one version of the audio
    # types per module and V5 is a superset of V4.
    'system_ext/lib64/libwfdservice.so': blob_fixup().replace_needed(
        'android.media.audio.common.types-V4-cpp.so',
        'android.media.audio.common.types-V5-cpp.so',
    ),
    # Source libraries link graphics.allocator V2 (a superset of V1) and the build
    # allows only one version per module, so move every V1 user to V2.
    (
        'odm/lib64/camera/com.qti.sensor.pradofront2.so',
        'odm/lib64/camera/com.qti.sensor.pradofront.so',
        'odm/lib64/camera/com.qti.sensor.pradomain.so',
        'odm/lib64/camera/com.qti.sensor.pradomono.so',
        'odm/lib64/libextensionlayer.so',
        'vendor/bin/aecxsimulator',
        'vendor/lib64/camera/components/com.qti.node.depthprovider.so',
        'vendor/lib64/camera/components/com.qti.node.depth.so',
        'vendor/lib64/camera/components/com.qti.node.dewarp.so',
        'vendor/lib64/camera/components/com.qti.node.eisv2.so',
        'vendor/lib64/camera/components/com.qti.node.eisv3.so',
        'vendor/lib64/camera/components/com.qti.node.evadepth.so',
        'vendor/lib64/camera/components/com.qti.node.gme.so',
        'vendor/lib64/camera/components/com.qti.node.gyrornn.so',
        'vendor/lib64/camera/components/com.qti.node.hdr10pgen.so',
        'vendor/lib64/camera/components/com.qti.node.hdr10phist.so',
        'vendor/lib64/camera/components/com.qti.node.itofpreprocess.so',
        'vendor/lib64/camera/components/com.qti.node.mlinference.so',
        'vendor/lib64/camera/components/com.qti.node.ml.so',
        'vendor/lib64/camera/components/com.qti.node.seg.so',
        'vendor/lib64/camera/components/com.qti.node.swec.so',
        'vendor/lib64/camera/components/com.qti.node.swregistration.so',
        'vendor/lib64/camera/components/com.qti.stats.cnndriver.so',
        'vendor/lib64/camera/components/libdepthmapwrapper_itof.so',
        'vendor/lib64/camera/components/libdepthmapwrapper_secure.so',
        'vendor/lib64/camera/com.qti.eeprom.gt24p128c2csli_imx766.so',
        'vendor/lib64/camera/com.qti.eeprom.gt24p64b_imx688.so',
        'vendor/lib64/camera/com.qti.eeprom.irs2381c_polar.so',
        'vendor/lib64/camera/com.qti.eeprom.truly_cmb433.so',
        'vendor/lib64/camera/com.qti.ois.bu63169gwz.so',
        'vendor/lib64/camera/com.qti.ois.dw9784.so',
        'vendor/lib64/camera/com.qti.sensor.camano_imx688.so',
        'vendor/lib64/camera/com.qti.sensor.camano_imx766.so',
        'vendor/lib64/camera/com.qti.sensor.camano_ov64b40.so',
        'vendor/lib64/camera/com.qti.sensor.camano_s5k3m5.so',
        'vendor/lib64/camera/com.qti.sensor.imx362.so',
        'vendor/lib64/camera/com.qti.sensor.imx363.so',
        'vendor/lib64/camera/com.qti.sensor.imx376.so',
        'vendor/lib64/camera/com.qti.sensor.imx386.so',
        'vendor/lib64/camera/com.qti.sensor.imx476.so',
        'vendor/lib64/camera/com.qti.sensor.imx481.so',
        'vendor/lib64/camera/com.qti.sensor.imx519.so',
        'vendor/lib64/camera/com.qti.sensor.imx563.so',
        'vendor/lib64/camera/com.qti.sensor.imx576.so',
        'vendor/lib64/camera/com.qti.sensor.imx586.so',
        'vendor/lib64/camera/com.qti.sensor.imx588.so',
        'vendor/lib64/camera/com.qti.sensor.imx686.so',
        'vendor/lib64/camera/com.qti.sensor.imx688.so',
        'vendor/lib64/camera/com.qti.sensor.imx766.so',
        'vendor/lib64/camera/com.qti.sensor.max7366_6dof.so',
        'vendor/lib64/camera/com.qti.sensor.max7366_eyetrack.so',
        'vendor/lib64/camera/com.qti.sensor.max7366_ov6211.so',
        'vendor/lib64/camera/com.qti.sensor.max7366_ov9282.so',
        'vendor/lib64/camera/com.qti.sensor.ov13855.so',
        'vendor/lib64/camera/com.qti.sensor.ov64b40.so',
        'vendor/lib64/camera/com.qti.sensor.ov7251.so',
        'vendor/lib64/camera/com.qti.sensor.s5k2l7.so',
        'vendor/lib64/camera/com.qti.sensor.s5k2x5sp.so',
        'vendor/lib64/camera/com.qti.sensor.s5k33dxx.so',
        'vendor/lib64/camera/com.qti.sensor.s5k3m5.so',
        'vendor/lib64/camera/com.qti.sensor.s5k3p9.so',
        'vendor/lib64/camera/com.qti.sensor.s5k4h7.so',
        'vendor/lib64/camera/com.qti.sensor.s5k5e9yu05.so',
        'vendor/lib64/camera/com.qti.sensor.s5k5e9yx04.so',
        'vendor/lib64/camera/com.qti.sensor.s5khp1s.so',
        'vendor/lib64/camera/com.qti.sensor.s5kjd1sp.so',
        'vendor/lib64/com.qti.camx.chiiqutils.so',
        'vendor/lib64/com.qti.chiusecaseselector.so',
        'vendor/lib64/com.qti.feature2.afbrckt.so',
        'vendor/lib64/com.qti.feature2.anchorsync.so',
        'vendor/lib64/com.qti.feature2.demux.so',
        'vendor/lib64/com.qti.feature2.derivedoffline.so',
        'vendor/lib64/com.qti.feature2.fusion.so',
        'vendor/lib64/com.qti.feature2.generic.so',
        'vendor/lib64/com.qti.feature2.gs.milos.so',
        'vendor/lib64/com.qti.feature2.hdr.so',
        'vendor/lib64/com.qti.feature2.mcreprocrt.so',
        'vendor/lib64/com.qti.feature2.memcpy.so',
        'vendor/lib64/com.qti.feature2.metadataserializer.so',
        'vendor/lib64/com.qti.feature2.mfsr.milos.so',
        'vendor/lib64/com.qti.feature2.mfsr.so',
        'vendor/lib64/com.qti.feature2.ml.so',
        'vendor/lib64/com.qti.feature2.mux.so',
        'vendor/lib64/com.qti.feature2.qcfa.so',
        'vendor/lib64/com.qti.feature2.rawhdr.so',
        'vendor/lib64/com.qti.feature2.realtimeserializer.so',
        'vendor/lib64/com.qti.feature2.rtmcx.so',
        'vendor/lib64/com.qti.feature2.rt.so',
        'vendor/lib64/com.qti.feature2.serializer.so',
        'vendor/lib64/com.qti.feature2.statsregeneration.so',
        'vendor/lib64/com.qti.feature2.stub.so',
        'vendor/lib64/com.qti.feature2.swmf.so',
        'vendor/lib64/com.qti.qseeutils.so',
        'vendor/lib64/com.qualcomm.mcx.distortionmapper.so',
        'vendor/lib64/com.qualcomm.mcx.linearmapper.so',
        'vendor/lib64/com.qualcomm.mcx.nonlinearmapper.so',
        'vendor/lib64/com.qualcomm.mcx.policy.mfl.so',
        'vendor/lib64/com.qualcomm.qti.mcx.usecase.extension.so',
        'vendor/lib64/hw/camera.qcom.milos.so',
        'vendor/lib64/hw/camera.qcom.so',
        'vendor/lib64/hw/com.qti.chi.offline.so',
        'vendor/lib64/hw/com.qti.chi.override.so',
        'vendor/lib64/libcamerapostproc.so',
        'vendor/lib64/libcamxhwnodecontext.so',
        'vendor/lib64/libcamxifestriping.so',
        'vendor/lib64/libcamximageformatutils.so',
        'vendor/lib64/libcamxncsdatafactory.so',
        'vendor/lib64/libchifeature2.so',
        'vendor/lib64/libcommonchiutils.so',
        'vendor/lib64/libhme.so',
        'vendor/lib64/libipebpsstriping170.so',
        'vendor/lib64/libipebpsstriping480.so',
        'vendor/lib64/libipebpsstriping.so',
        'vendor/lib64/libisphwsetting.so',
        'vendor/lib64/libjpege.so',
        'vendor/lib64/libmctfengine_stub.so',
        'vendor/lib64/libmfec.so',
        'vendor/lib64/libmmcamera_bestats.so',
        'vendor/lib64/libmmcamera_cac.so',
        'vendor/lib64/libmmcamera_lscv35.so',
        'vendor/lib64/libmmcamera_mfnr.so',
        'vendor/lib64/libmmcamera_mfnr_t4.so',
        'vendor/lib64/libmmcamera_pdpc.so',
        'vendor/lib64/libmmcamera_pnc.so',
        'vendor/lib64/libopestriping.so',
        'vendor/lib64/libtfestriping.so',
        'vendor/lib64/libubifocus.so',
        'vendor/lib64/vendor.oplus.hardware.camera.aon-service-impl.so',
        'vendor/lib64/vendor.qti.hardware.camera.aon-service-impl.so',
        'vendor/lib64/vendor.qti.hardware.camera.offlinecamera-service-impl.so',
        'vendor/lib64/vendor.qti.hardware.camera.postproc@1.0-service-impl.so',
    ): blob_fixup().replace_needed(
        'android.hardware.graphics.allocator-V1-ndk.so',
        'android.hardware.graphics.allocator-V2-ndk.so',
    ),
    # Stock takes these from its Android 14 VNDK; LineageOS's shims supply the
    # symbols that the current libraries no longer export.
    (
        'vendor/bin/qcc-vendor',
        'vendor/bin/qms',
        'vendor/bin/xtra-daemon',
        'vendor/lib64/libcne.so',
        'vendor/lib64/libqcc_sdk.so',
        'vendor/lib64/libqms_client.so',
    ): blob_fixup().add_needed('libbinder_shim.so'),
    'vendor/lib64/vendor.libdpmframework.so': blob_fixup()
    .add_needed('libbinder_shim.so')
    .add_needed('libhidlbase_shim.so'),
    (
        'odm/lib64/vendor.oplus.hardware.virtual_device.camera.manager@1.0-impl.so',
        'vendor/lib64/libcwb_qcom_aidl.so',
    ): blob_fixup().add_needed('libui_shim.so'),
    'vendor/lib64/libqcodec2_core.so': blob_fixup().add_needed('libcodec2_shim.so'),
    'odm/bin/hw/vendor-oplus-hardware-performance-V1-service': blob_fixup()
    .add_needed('libprocessgroup_shim.so'),
    # Stock's TensorFlow Lite has the XNNPack delegate that libVoiceSdk needs and
    # the source build does not, so it ships beside the source one.
    'vendor/lib64/libtensorflowlite_c_stock.so': blob_fixup().fix_soname(),
    'vendor/lib64/libVoiceSdk.so': blob_fixup().replace_needed(
        'libtensorflowlite_c.so',
        'libtensorflowlite_c_stock.so',
    ),
    # Stock init skips these bad lines at run time, but the build's
    # host_init_verifier rejects the file. Remove only what init ignores.
    (
        'odm/etc/init/init.network.rc',
        'odm/etc/init/occe_create.rc',
    ): blob_fixup().regex_replace(r'(?ms)^[ \t]*/\*.*?\*/[ \t\r]*$\n?', ''),
    # The shell "if" is not init syntax, and its body is for another SoC (SM6450).
    'odm/etc/init/vendor.oplus.hardware.cryptoeng@1.0-service_FDE.rc': blob_fixup()
    .regex_replace(r'(?ms)^[ \t]+if \[.*?^[ \t]+fi[ \t]*$\n?', ''),
    # HIDL names unknown to the verifier; only used to start these on demand.
    (
        'odm/etc/init/virtualcameraprovider.rc',
        'vendor/etc/init/vendor.qti.hardware.wifi.wifilearner@1.0-service.rc',
    ): blob_fixup().regex_replace(r'(?m)^[ \t]+interface [^ \n]+@\d\.\d::.*\n', ''),
    # Services without "user" already run as root; say so.
    'odm/etc/init/vendor-oplus-hardware-transfer@1.0-service.rc': blob_fixup()
    .regex_replace(r'(?m)^(service .*)$', r'\1\n    user root'),
    'vendor/etc/init/nicmd.rc': blob_fixup()
    .regex_replace(r'(?m)^(service .*)$', r'\1\n    user root'),
    'vendor/etc/init/vendor.dpmd.rc': blob_fixup()
    .regex_replace(r'(?m)^(service .*)$', r'\1\n    user root'),
    # Services whose program is not shipped: factory, debug and telemetry
    # tools, a reload script for another Wi-Fi chip, and 32-bit wfdservice,
    # which stock does not have either. See HANDOFF.md.
    'system_ext/etc/init/wfdservice.rc': drop_services('wfdservice'),
    'odm/etc/init/init.omcf.rc': drop_services(
        'omcf-system-sh', 'omcf-radio-sh', 'omcf-root-sh'
    ),
    'odm/etc/init/hw/init.oplus.wifi.rc': drop_services(
        'oplus_dump_netcfg', 'WifibdfVersion', 'execute_ipcb_trace', 'bsp_debug'
    ),
    'odm/etc/init/init.oplus.bt.rc': drop_services(
        'changessrfileperm', 'qti-hsuart-debug'
    ),
    'odm/etc/init/subsys_daemon.rc': drop_services('copyDcsOlog', 'subsys-sh'),
    'odm/etc/init/vendor_engineermode.rc': drop_services(
        'startDiagSocket', 'stopDiagSocket'
    ).regex_replace(r'(?m)^.*engineer_vendor_shell\.sh.*\n', ''),
    'odm/etc/init/init.vendor.oplus.connectivity.rc': drop_services(
        'wifiDriverReload', 'triggerwifidump', 'clearWifiDumpFile',
        'rusWifiPreBootCheck', 'rusWifiObjsPreUpgrade', 'pciSpeedNormal',
        'pciSpeedHigh', 'enablebtclog', 'disablebtclog', 'enablefixrate',
        'disablefixrate', 'wifiFixedTxpower', 'disableRAControlInULLMode',
        'enableRAControlInULLMode', 'setBeamSwitchGPIOHigh',
        'setBeamSwitchGPIOLow',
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
