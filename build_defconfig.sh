# Common Moto configuration for building GKI-based kernels
# Copyright (c) 2023, Motorola. All rights reserved.

LOCAL_KERNEL_DIR=kernel_platform/msm-kernel
LOCAL_ARCH=arm64
LOCAL_MSM_ARCH=$1
LOCAL_BOARD_KERNEL_VARIANT=$2
LOCAL_TARGET_PRODUCT=$3

TARGET_PRODUCT_NAME=${LOCAL_TARGET_PRODUCT%%_*}
TARGET_PRODUCT_TYPE=${LOCAL_TARGET_PRODUCT#*_}

MOTO_TARGET_DEFCONFIG=${LOCAL_KERNEL_DIR}/arch/${LOCAL_ARCH}/configs/vendor/ext_config/moto_fragment.config
MOTO_DEFCONFIG_FRAGMENTS=""

echo "kerry: moto fragment config: MSM_ARCH=${LOCAL_MSM_ARCH} LOCAL_TARGET_PRODUCT=$LOCAL_TARGET_PRODUCT TARGET_PRODUCT_NAME=$TARGET_PRODUCT_NAME TARGET_PRODUCT_TYPE=$TARGET_PRODUCT_TYPE"

function apply_fragment() {
	if [ -e "$1" ]; then
		MOTO_DEFCONFIG_FRAGMENTS="${MOTO_DEFCONFIG_FRAGMENTS} $1"
		echo "apply_fragment: $1"
	fi
}

function add_moto_defconfig_fragments()
{
	if [[ "${LOCAL_BOARD_KERNEL_VARIANT}" =~ ^(gki|consolidate)$ ]]; then
		apply_fragment ${LOCAL_KERNEL_DIR}/arch/${LOCAL_ARCH}/configs/vendor/ext_config/moto-${LOCAL_MSM_ARCH}.config
		apply_fragment ${LOCAL_KERNEL_DIR}/arch/${LOCAL_ARCH}/configs/vendor/ext_config/moto-${LOCAL_MSM_ARCH}-${TARGET_PRODUCT_NAME}.config

		# factory config takes effect in both gki and consolidate varaints
		if [ "$TARGET_PRODUCT_TYPE" == "factory" ]; then
			apply_fragment ${LOCAL_KERNEL_DIR}/arch/${LOCAL_ARCH}/configs/vendor/ext_config/factory-${LOCAL_MSM_ARCH}.config
			apply_fragment ${LOCAL_KERNEL_DIR}/arch/${LOCAL_ARCH}/configs/vendor/ext_config/factory-${LOCAL_MSM_ARCH}-${TARGET_PRODUCT_NAME}.config
		fi

		if [ "${LOCAL_BOARD_KERNEL_VARIANT}" == gki ]; then
			apply_fragment ${LOCAL_KERNEL_DIR}/arch/${LOCAL_ARCH}/configs/vendor/ext_config/moto-${LOCAL_MSM_ARCH}-gki.config
			return
		fi
		apply_fragment ${LOCAL_KERNEL_DIR}/arch/${LOCAL_ARCH}/configs/vendor/ext_config/debug-${LOCAL_MSM_ARCH}.config
		apply_fragment ${LOCAL_KERNEL_DIR}/arch/${LOCAL_ARCH}/configs/vendor/ext_config/debug-${LOCAL_MSM_ARCH}-${TARGET_PRODUCT_NAME}.config
	fi
}

function generate_moto_defconfig()
{
	out_file=$1
	echo "# this is auto generated moto_fragment.config" > $out_file
	echo "#" >> $out_file
	while [ x"$2" != x"" ]
	do
		cat $2 >> $out_file
		echo "" >> $out_file
		shift
	done
}

#
# make combined defconfig file
#---------------------------------------
add_moto_defconfig_fragments

echo "kerry  MOTO_TARGET_DEFCONFIG=${MOTO_TARGET_DEFCONFIG} MOTO_DEFCONFIG_FRAGMENTS=${MOTO_DEFCONFIG_FRAGMENTS}"
generate_moto_defconfig ${MOTO_TARGET_DEFCONFIG} ${MOTO_DEFCONFIG_FRAGMENTS}
