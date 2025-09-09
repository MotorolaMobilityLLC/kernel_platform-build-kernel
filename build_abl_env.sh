# Common Moto configuration for building GKI-based kernels
# Copyright (c) 2023, Motorola. All rights reserved.

LOCAL_PATH=$(pwd)
LOCAL_EDK2_DIR=kernel_platform/bootable/bootloader/edk2
LOCAL_TARGET_PRODUCT=$1
LOCAL_BUILD_ID=$2
LOCAL_BUILD_NUMBER=$3
LOCAL_BOARD_QCOM_CHIPSET=$4
LOCAL_MAKE_FACT=$5

TARGET_PRODUCT_NAME=${LOCAL_TARGET_PRODUCT%%_*}
TARGET_PRODUCT_TYPE=${LOCAL_TARGET_PRODUCT#*_}

cd ${LOCAL_EDK2_DIR}
GIT_SHA=$(python BaseTools/Scripts/get_git_sha.py)
cd ${LOCAL_PATH}
MOTO_TARGET_PRODUCT_BZL=${LOCAL_EDK2_DIR}/mmi_abl_env.bzl

echo "moto product : LOCAL_TARGET_PRODUCT=$LOCAL_TARGET_PRODUCT TARGET_PRODUCT_NAME=$TARGET_PRODUCT_NAME TARGET_PRODUCT_TYPE=$TARGET_PRODUCT_TYPE GIT_SHA=$GIT_SHA"

HAB_SIGN_CONFIG_FILE=motorola/security/certs/hab_support/products/$TARGET_PRODUCT_NAME/DEFAULT_HAB_SIGN_INFO.txt
LOCAL_USE_4096_AVB_KEY=$(grep HAB_USING_AVB_4096 $HAB_SIGN_CONFIG_FILE | awk '{print $2}')
echo "AVB: using 4096 key for verified = $LOCAL_USE_4096_AVB_KEY"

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
	mmi_abl_config_env="TARGET_PRODUCT_NAME=${TARGET_PRODUCT_NAME}"
	mmi_abl_config_env=${mmi_abl_config_env}" TARGET_PRODUCT_TYPE=${TARGET_PRODUCT_TYPE}"
	mmi_abl_config_env=${mmi_abl_config_env}" TARGET_PRODUCT=${LOCAL_TARGET_PRODUCT}"
	mmi_abl_config_env=${mmi_abl_config_env}" BUILD_ID=${LOCAL_BUILD_ID}"
	mmi_abl_config_env=${mmi_abl_config_env}" BUILD_NUMBER=${LOCAL_BUILD_NUMBER}"
	mmi_abl_config_env=${mmi_abl_config_env}" GIT_SHA=${GIT_SHA}"
	mmi_abl_config_env=${mmi_abl_config_env}" BOARD_QCOM_CHIPSET=${LOCAL_BOARD_QCOM_CHIPSET}"
	mmi_abl_config_env=${mmi_abl_config_env}" MAKE_FACT=${LOCAL_MAKE_FACT}"
	mmi_abl_config_env=${mmi_abl_config_env}" USE_4096_AVB_KEY=${LOCAL_USE_4096_AVB_KEY}"
	echo "extra_mmi_build_config_env=\"$mmi_abl_config_env\"" >> $out_file

	update_file_if_changed $target_config $out_file
}

generate_moto_product_info ${MOTO_TARGET_PRODUCT_BZL}
