# Common Moto configuration for building GKI-based kernels
# Copyright (c) 2023, Motorola. All rights reserved.

LOCAL_KERNEL_DIR=kernel_platform/soc-repo
LOCAL_TARGET_PRODUCT=$1
BOARD_KERNEL_TARGET=$2
BOARD_KERNEL_VARIANT=$3

TARGET_PRODUCT_NAME=${LOCAL_TARGET_PRODUCT%%_*}
TARGET_PRODUCT_TYPE=${LOCAL_TARGET_PRODUCT#*_}

MOTO_TARGET_PRODUCT_BZL=${LOCAL_KERNEL_DIR}/moto_product.bzl

echo "moto product : LOCAL_TARGET_PRODUCT=$LOCAL_TARGET_PRODUCT TARGET_PRODUCT_NAME=$TARGET_PRODUCT_NAME TARGET_PRODUCT_TYPE=$TARGET_PRODUCT_TYPE BOARD_KERNEL_TARGET=${BOARD_KERNEL_TARGET} BOARD_KERNEL_VARIANT=${BOARD_KERNEL_VARIANT}"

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

function generate_moto_product_info()
{
	target_config=$1
	out_file="${target_config}.tmp"
	echo "# this is auto generated moto kernel product config" > $out_file
	echo "mmi_product_name = \"${TARGET_PRODUCT_NAME}\"" >> $out_file
	echo "mmi_product_type = \"${TARGET_PRODUCT_TYPE}\"" >> $out_file
	echo "build_target = \"${BOARD_KERNEL_TARGET}\"" >> $out_file
	echo "build_variant = \"${BOARD_KERNEL_VARIANT}\"" >> $out_file

	update_file_if_changed $target_config $out_file
}

generate_moto_product_info ${MOTO_TARGET_PRODUCT_BZL}
