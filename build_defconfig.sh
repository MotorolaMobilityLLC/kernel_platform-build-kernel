# Common Moto configuration for building GKI-based kernels
# Copyright (c) 2025, Motorola. All rights reserved.

LOCAL_KERNEL_DIR=kernel_platform/soc-repo/
LOCAL_MSM_ARCH=$1
LOCAL_BOARD_KERNEL_VARIANT=$2
LOCAL_TARGET_PRODUCT=$3

TARGET_PRODUCT_NAME=${LOCAL_TARGET_PRODUCT%%_*}
TARGET_PRODUCT_TYPE=${LOCAL_TARGET_PRODUCT#*_}

MOTO_TARGET_DEFCONFIG_PERF=${LOCAL_KERNEL_DIR}/configs/ext_config/moto_perf_config.bzl
MOTO_TARGET_DEFCONFIG_CONSOLIDATE=${LOCAL_KERNEL_DIR}/configs/ext_config/moto_consolidate_config.bzl
MOTO_DEFCONFIG_FRAGMENTS=""

echo "moto fragment config: MSM_ARCH=${LOCAL_MSM_ARCH} LOCAL_TARGET_PRODUCT=$LOCAL_TARGET_PRODUCT TARGET_PRODUCT_NAME=$TARGET_PRODUCT_NAME TARGET_PRODUCT_TYPE=$TARGET_PRODUCT_TYPE"

function apply_fragment() {
	if [ -e "$1" ]; then
		MOTO_DEFCONFIG_FRAGMENTS="${MOTO_DEFCONFIG_FRAGMENTS} $1"
		echo "apply_fragment: $1"
	fi
}

function add_moto_defconfig_fragments()
{
	apply_fragment ${LOCAL_KERNEL_DIR}configs/ext_config/moto-${LOCAL_MSM_ARCH}.config
	apply_fragment ${LOCAL_KERNEL_DIR}configs/ext_config/moto-${LOCAL_MSM_ARCH}-${TARGET_PRODUCT_NAME}.config
	# factory config takes effect in both perf and consolidate varaints
	if [ "$TARGET_PRODUCT_TYPE" == "factory" ]; then
		apply_fragment ${LOCAL_KERNEL_DIR}/configs/ext_config/factory-${LOCAL_MSM_ARCH}.config
		apply_fragment ${LOCAL_KERNEL_DIR}/configs/ext_config/factory-${LOCAL_MSM_ARCH}-${TARGET_PRODUCT_NAME}.config
	fi

	if [ "$1" == perf ]; then
		apply_fragment ${LOCAL_KERNEL_DIR}/configs/ext_config/moto-${LOCAL_MSM_ARCH}-perf.config
	fi
	if [ "$1" == consolidate ]; then
		apply_fragment ${LOCAL_KERNEL_DIR}/configs/ext_config/debug-${LOCAL_MSM_ARCH}.config
		apply_fragment ${LOCAL_KERNEL_DIR}/configs/ext_config/debug-${LOCAL_MSM_ARCH}-${TARGET_PRODUCT_NAME}.config
	fi
}

# when target file is not same with tmp file, update target file
# arg1: target file
# arg2: auto-generged tmp file
function update_file_if_changed()
{
	target_file=$1
	new_tmp_file=$2
	if [ -e "$target_file" ]; then
		diff $new_tmp_file $target_file
		if [ "$?" != "0" ]; then
			echo "$target_file has been changed, update it"
			cp $new_tmp_file $target_file
		else
			echo "$target_file has not been changed"
		fi
	else
		echo "$target_file doesn't exist, create it"
		cp $new_tmp_file $target_file
	fi
	rm ${new_tmp_file}
}

function generate_moto_defconfig()
{
	target_config=$2
	out_file="${target_config}.tmp"
	echo "moto_$1_config = {" > $out_file
	echo "    # keep sorted" >> $out_file
	while [ x"$3" != x"" ]
	do
#		echo "$3"
		cat $3 >> $out_file
		echo "" >> $out_file
		shift
	done
	echo "}" >> $out_file
	sed -i '/^#/d' $out_file
	sed -i '/^$/d' $out_file
	update_file_if_changed $target_config $out_file
}

#
# make combined defconfig file
#---------------------------------------
add_moto_defconfig_fragments  perf


echo "MOTO_TARGET_DEFCONFIG_PERF=${MOTO_TARGET_DEFCONFIG_PERF} MOTO_DEFCONFIG_FRAGMENTS=${MOTO_DEFCONFIG_FRAGMENTS}"
generate_moto_defconfig perf ${MOTO_TARGET_DEFCONFIG_PERF} ${MOTO_DEFCONFIG_FRAGMENTS}

MOTO_DEFCONFIG_FRAGMENTS=""
add_moto_defconfig_fragments  consolidate
echo "MOTO_TARGET_DEFCONFIG_CONSOLIDATE=${MOTO_TARGET_DEFCONFIG_CONSOLIDATE} MOTO_DEFCONFIG_FRAGMENTS=${MOTO_DEFCONFIG_FRAGMENTS}"
generate_moto_defconfig consolidate ${MOTO_TARGET_DEFCONFIG_CONSOLIDATE} ${MOTO_DEFCONFIG_FRAGMENTS}

TOPDIR=`pwd`
cd kernel_platform && ln -fs ../motorola
cd ${TOPDIR}
