#! /vendor/bin/sh

# Copyright (c) 2013-2014, 2019 The Linux Foundation. All rights reserved.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions are met:
#     * Redistributions of source code must retain the above copyright
#       notice, this list of conditions and the following disclaimer.
#     * Redistributions in binary form must reproduce the above copyright
#       notice, this list of conditions and the following disclaimer in the
#       documentation and/or other materials provided with the distribution.
#     * Neither the name of The Linux Foundation nor
#       the names of its contributors may be used to endorse or promote
#       products derived from this software without specific prior written
#       permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
# AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND
# NON-INFRINGEMENT ARE DISCLAIMED.  IN NO EVENT SHALL THE COPYRIGHT OWNER OR
# CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
# EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
# PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS;
# OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY,
# WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR
# OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF
# ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
#

#
# start ril-daemon only for targets on which radio is present
#
baseband=`getprop ro.baseband`
sgltecsfb=`getprop persist.vendor.radio.sglte_csfb`
datamode=`getprop persist.vendor.data.mode`
low_ram=`getprop ro.config.low_ram`
# DuYuanhua@NETWORK.DATA.11226142, 2026/04/03, do not start vendor.dataqti for light_base
os_type=`getprop ro.oplus.os_type`
region=`getprop ro.vendor.oplus.version`
debug_switch=`getprop persist.vendor.dpm.test`
# damon.chen@NETWORK.DATA.11685333, 2026/07/14, get platform for special platform check
platform=`getprop ro.board.platform`

# damon.chen@NETWORK.DATA.11685333, 2026/07/14, light_high/light_low for special platforms follow light_base trim
special_platforms="parrot bengal volcano crow malabar sun"

is_special_platform()
{
    for p in $special_platforms; do
        if [ "$platform" = "$p" ]; then
            return 0
        fi
    done
    return 1
}

# damon.chen@NETWORK.DATA.11685333, 2026/07/14, only cut on light_high/light_low for special platforms
is_light_high_or_low()
{
    if [ "$os_type" = "light_high" ] || [ "$os_type" = "light_low" ]; then
        return 0
    fi
    return 1
}

case "$baseband" in
    "apq" | "sda" | "qcs" )
    setprop ro.vendor.radio.noril yes
    stop vendor.ril-daemon
    stop vendor.qcrild
    stop vendor.qcrild2
    stop vendor.qcrild3
esac

case "$baseband" in
    "msm" | "csfb" | "svlte2a" | "mdm" | "mdm2" | "sglte" | "sglte2" | "dsda2" | "unknown" | "dsda3" | "sdm" | "sdx" | "sm6")

    # start qcrild only for targets on which modem is present
    # modemvalue 0x0 indicates Modem online
    # modemvalue 0x1 indicates Modem IP is not functional or disabled
    # modemvalue 0x2 indicates Modem offline
    modemvalue="0x0"
    if [ -f /sys/devices/soc0/modem ]; then
        modemvalue=`cat /sys/devices/soc0/modem`
    fi

    if [ $modemvalue != "0x1" ] && [ $modemvalue != "0x2" ]; then
        start vendor.qcrild

        case "$baseband" in
            "svlte2a" | "csfb")
              start qmiproxy
            ;;
            "sglte" | "sglte2" )
              if [ "x$sgltecsfb" != "xtrue" ]; then
                  start qmiproxy
              else
                  setprop persist.vendor.radio.voice.modem.index 0
              fi
            ;;
        esac

        multisim=`getprop persist.radio.multisim.config`

        if [ "$multisim" = "dsds" ] || [ "$multisim" = "dsda" ]; then
            start vendor.qcrild2
        elif [ "$multisim" = "tsts" ]; then
            start vendor.qcrild2
            start vendor.qcrild3
        fi

        case "$datamode" in
            "tethered")
                start vendor.dataqti
                adpl_managed_by_diag=`getprop persist.vendor.diag.manage_adpl`
                if [ "$low_ram" != "true" ] && [ "$adpl_managed_by_diag" != "1" ]; then
                  start vendor.dataadpl
                fi
                ;;
            "concurrent")
                # ifndef OPLUS_EDIT
                # DuYuanhua@NETWORK.DATA.11153591, 2026/03/16, do not start vendor.dataqti for light_base
                # start vendor.dataqti
                # else
                if [ "$os_type" != "light_base" ]; then
                    # damon.chen@NETWORK.DATA.11685333, 2026/07/14, do not start vendor.dataqti for special platforms on light_high/light_low
                     if ! is_special_platform || ! is_light_high_or_low; then
                      start vendor.dataqti
                    fi
                fi
                # endif
                adpl_managed_by_diag=`getprop persist.vendor.diag.manage_adpl`
                if [ "$low_ram" != "true" ] && [ "$adpl_managed_by_diag" != "1" ]; then
                  start vendor.dataadpl
                fi
                ;;
            *)
                ;;
        esac
    else
        setprop ro.vendor.radio.noril yes
        stop vendor.qcrild
        stop vendor.qcrild2
        stop vendor.qcrild3
    fi
esac

#
# Allow persistent faking of bms
# User needs to set fake bms charge in persist.vendor.bms.fake_batt_capacity
#
fake_batt_capacity=`getprop persist.vendor.bms.fake_batt_capacity`
case "$fake_batt_capacity" in
    "") ;; #Do nothing here
    * )
    echo "$fake_batt_capacity" > /sys/class/power_supply/battery/capacity
    ;;
esac

# DuYuanhua@NETWORK.DATA.11226142, 2026/04/02, do not start vendor.dpmd and tcmd for light_base domestic devices
# damon.chen@NETWORK.DATA.11685333, 2026/07/14, do not start vendor.dpmd and tcmd for special platforms on light_high/light_low
if { [ "$os_type" = "light_base" ] && [ "$region" = "cn" ]; } || { is_special_platform && is_light_high_or_low; }; then
    if [ "$debug_switch" = "true" ]; then
        setprop persist.vendor.dpm.vndr.halservice.enable 1
        setprop persist.vendor.dpm.vndr.feature 11
        setprop persist.vendor.tcmd.feature 1
    else
        setprop persist.vendor.dpm.vndr.halservice.enable 0
        setprop persist.vendor.dpm.vndr.feature 0
        setprop persist.vendor.tcmd.feature 0
    fi
fi