# Common Moto configuration for building GKI-based kernels
# Copyright (c) 2024, Motorola. All rights reserved.

LOCAL_KERNEL_DIR=kernel_platform/msm-kernel
LOCAL_ARCH=arm64
LOCAL_MSM_ARCH=$1
LOCAL_BOARD_KERNEL_VARIANT=$2
LOCAL_TARGET_PRODUCT=$3

TARGET_PRODUCT_NAME=${LOCAL_TARGET_PRODUCT%%_*}
TARGET_PRODUCT_TYPE=${LOCAL_TARGET_PRODUCT#*_}

MOTO_TARGET_VENDOR_BLOCKLIST=${LOCAL_KERNEL_DIR}/modules.vendor_blocklist.msm.moto
MSM_VENDOR_BLOCKLIST=${LOCAL_KERNEL_DIR}/modules.vendor_blocklist.msm.${LOCAL_MSM_ARCH}
MOTO_PRODUCT_VENDOR_BLOCKLIST=${LOCAL_KERNEL_DIR}/modules.vendor_blocklist.msm.${TARGET_PRODUCT_NAME}

echo "moto fragment config: MSM_ARCH=${LOCAL_MSM_ARCH} LOCAL_TARGET_PRODUCT=$LOCAL_TARGET_PRODUCT TARGET_PRODUCT_NAME=$TARGET_PRODUCT_NAME TARGET_PRODUCT_TYPE=$TARGET_PRODUCT_TYPE"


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

function generate_moto_vendor_blocklist()
{
	target_config=$1
	out_file="${target_config}.tmp"
	echo "# this is auto generated modules.vendor_blocklist.msm.moto" > $out_file
	#echo "#" >> $out_file
	while [ x"$3" != x"" ]
	do
		cat $2 >> $out_file
		echo "# moto vendor_blocklist" >> $out_file
		cat $3 >> $out_file
		shift
	done
	update_file_if_changed $target_config $out_file
}

#
# make moto_vendor_blocklist file
#---------------------------------------

echo "MOTO_TARGET_VENDOR_BLOCKLIST=${MOTO_TARGET_VENDOR_BLOCKLIST} MSM_VENDOR_BLOCKLIST=${MSM_VENDOR_BLOCKLIST} MOTO_PRODUCT_VENDOR_BLOCKLIST=${MOTO_PRODUCT_VENDOR_BLOCKLIST}"
generate_moto_vendor_blocklist ${MOTO_TARGET_VENDOR_BLOCKLIST} ${MSM_VENDOR_BLOCKLIST} ${MOTO_PRODUCT_VENDOR_BLOCKLIST}
