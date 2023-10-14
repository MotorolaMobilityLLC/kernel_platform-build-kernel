# Common Moto configuration for building GKI-based kernels
# Copyright (c) 2023, Motorola. All rights reserved.

LOCAL_KERNEL_DIR=kernel_platform/msm-kernel
LOCAL_MSM_ARCH=$1
LOCAL_BOARD_KERNEL_VARIANT=$2
LOCAL_TARGET_PRODUCT=$3

TARGET_PRODUCT_NAME=${LOCAL_TARGET_PRODUCT%%_*}
TARGET_PRODUCT_TYPE=${LOCAL_TARGET_PRODUCT#*_}

MOTO_TARGET_DTB_LIST=kernel_platform/qcom/proprietary/devicetree/qcom/platform_dtb_list.bzl
MOTO_TARGET_DTBO_LIST=kernel_platform/qcom/proprietary/devicetree/qcom/platform_dtbo_list.bzl

echo "moto device tree list: MSM_ARCH=${LOCAL_MSM_ARCH} LOCAL_TARGET_PRODUCT=$LOCAL_TARGET_PRODUCT TARGET_PRODUCT_NAME=$TARGET_PRODUCT_NAME TARGET_PRODUCT_TYPE=$TARGET_PRODUCT_TYPE"

function generate_moto_dtb_list()
{
	out_file=$1
	echo "# this is auto generated moto device tree base list config" > $out_file
	case "${TARGET_PRODUCT_NAME}" in
		arcf)
			echo "mmi_dtb_list= [ { \"name\" : \"pineapple-arcf-base.dtb\"}, { \"name\" : \"pineapple-v2-arcf-base.dtb\" } ] " >> $out_file
			;;
		ctwov)
			echo "mmi_dtb_list= [ { \"name\" : \"pineapple-ctwov-base.dtb\"}, { \"name\" : \"pineapple-v2-ctwov-base.dtb\" } ] " >> $out_file
			;;
	esac
}

function generate_moto_dtbo_list()
{
	out_file=$1
	echo "# this is auto generated moto device tree overlay list config" > $out_file
	case "${TARGET_PRODUCT_NAME}" in
		arcf)
			echo "mmi_dtbo_list= [ { \"name\" : \"pineapple-arcf-evt1a-overlay.dtbo\" } ] " >> $out_file
			;;
		ctwov)
			echo "mmi_dtbo_list= [ { \"name\" : \"pineapple-ctwov-evb-overlay.dtbo\" } ] " >> $out_file
			;;
	esac
}

generate_moto_dtb_list ${MOTO_TARGET_DTB_LIST}
generate_moto_dtbo_list ${MOTO_TARGET_DTBO_LIST}
