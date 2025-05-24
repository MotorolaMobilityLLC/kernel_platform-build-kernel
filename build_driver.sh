#!/bin/bash
#
#------------------------------------------------------------------------------
# build_driver.sh : Moto script for building kernel driver module with ddk
#------------------------------------------------------------------------------
#set -e
#Sanitize host tools
ECHO=`which echo`
ECHO=${ECHO:-echo}

function usage() {
    echo "Description: build specific driver and output to bazel cache dir for quick dev and debug "
    echo ""
    echo "Usage: build_driver.sh module_path [module_name] [bazel_args]"
    echo "    module_path: the kervice device module path starting from android top root dir"
    echo "    module_name: optional."
    echo "         1. build the specify kernel module in the module_path"
    echo "         2. When the module_path has only one module, it will build the module when module_name is not set"
    echo "         3. When the module_path has more than one module, need to choose module when module_name is not set"
    echo ""
    echo "    bazel arguments:   can support bazel build arguments, examples:"
    echo "         --verbose_failures: If a command fails, print out the full command line."
    echo "         --debug_make_verbosity: print out more make debug info."
    echo ""
    echo "  Examples:"
    echo "    'build_driver.sh motorola/kernel/modules/drivers/misc/utag':        build utags driver "
    echo "    'build_driver.sh vendor/qcom/opensource/dsp-kernel':                build qcom frpc-adsprc drivers"
    echo "    'build_driver.sh vendor/qcom/opensource/touch-drivers':             select and build qcom touch drivers"
    echo "    'build_driver.sh vendor/qcom/opensource/touch-drivers goodix_ts':   build qcom goodix_ts touch drivers"
    echo ""
    echo "  Debug:"
    echo "    build_driver.sh motorola/kernel/modules/drivers/misc/utag --sandbox_debug --verbose_failures"
    echo "    build_driver.sh motorola/kernel/modules/drivers/misc/utag --sandbox_debug --debug_make_verbosity=V"
    echo ""
    echo ""
}

which whiptail > /dev/null 2>&1
if [ $? -eq 0 ]; then
    DIALOG_TOOL=whiptail
else
    which dialog > /dev/null 2>&1
    if [ $? -eq 0 ]; then
        DIALOG_TOOL=dialog
    fi
fi

function menumodules {
    local _ret=$1
    local default_answer=$2
    local modules

    echo "Checking available modules for ${MODULE_PATH}, default module is '$default_answer'"

    # create_modules_array modules count
    for target in ${MODULE_TARGETS}; do
        target_name=${target##*:}
        target_actual_name=${target_name#*_}
        target_actual_name=${target_actual_name#*_}
        target_actual_name=${target_actual_name//_makefiles/}
        modules+=("$target_actual_name")
    done

    for mod in ${modules[@]}; do
        module_list+="$mod "
    done
    echo module_list=$module_list
    if [ -z "$default_answer" ]; then
        default_answer=${modules[0]}
    else
        FILTER_MODULE=`echo $module_list | grep -o -w ${default_answer}`
        # Enforce that VARIANT is valid
        if [ "${FILTER_MODULE}" != "${default_answer}" ]; then
            echo "target module '$default_answer' is not valid, valid module list is:"
            for i in ${!modules[@]}; do
                printf '\t%d.  %s\n' $i "${modules[$i]}"
            done
            echo ""
            echo "build_driver.sh: Failed to set build target, exit"
            echo ""
            exit -1
        fi
        CHOSEN_MODULE=$default_answer
    fi

    if [ "${#modules[@]}" -eq "1" ]; then
        CHOSEN_MODULE=$default_answer
    fi

    set +e
    if [ -z "${CHOSEN_MODULE}" ] && [ -n "${DIALOG_TOOL}" ]; then
        local table=""
        for variant in ${modules[@]}; do
            table="${table} ${variant} ${variant}"
        done
        CHOSEN_MODULE=$(${DIALOG_TOOL} --notags \
                        --title "Available build modules" \
                        --menu "Please choose a build module" 0 0 20 \
                        ${table} 3>&1 1>&2 2>&3)
    fi
    # set -e
    while [ -z "${CHOSEN_MODULE}" ]; do
        if [ -z "${CHOSEN_MODULE}" ]; then
            echo
            echo "Module choices are:"
            for i in ${!modules[@]}; do
                printf '\t%d.  %s\n' $i "${modules[$i]}"
            done

            echo -n "Which would you like? [${default_answer}] "
            read CHOSEN_MODULE
        fi

        [ -z "${CHOSEN_MODULE}" ] && CHOSEN_MODULE=${default_answer} && break

        # If response is a number, then use it as an index into modules
        if (echo -n ${CHOSEN_MODULE} | grep -q -e "^[0-9][0-9]*$"); then
            if [ ${CHOSEN_MODULE} -lt "${#modules[@]}" ]; then
                CHOSEN_MODULE=${modules[${CHOSEN_MODULE}]}
                break
            fi
        fi

        FILTER_MODULE=`echo $module_list | grep -o -w ${CHOSEN_MODULE}`
        # Enforce that VARIANT is valid
        if [ "${FILTER_MODULE}" != "${CHOSEN_MODULE}" ]; then
            echo -n "${CHOSEN_MODULE} wasn't an option! Continue? [Y/n] "
            read cont
            if (echo -n $cont | grep -q -e "^[nN0]"); then
                echo ""
                echo "build_driver.sh: Failed to choose build target, exit"
                echo ""
                exit -1
            fi
            CHOSEN_MODULE=""
        else
            break
        fi
    done

    eval $_ret=${CHOSEN_MODULE}
}

BAZEL_ARGS=""
MODULE_PATH=""
DEFAULT_MODULE=""

while true
do
    if [ "$1" = "" ]; then
        break
    fi

    if [ "${1:0:2}" = "--" ]; then
        BAZEL_ARGS="${BAZEL_ARGS} $1"
        echo BAZEL_ARGS=$BAZEL_ARGS
    else
        if [ -z "$MODULE_PATH" ]; then
            MODULE_PATH=$1
            echo "MODULE_PATH=$1"
        else
            DEFAULT_MODULE=$1
            echo "DEFAULT_MODULE=$1"
        fi
    fi
    shift
done


if [ "$MODULE_PATH" == "" ]; then
    usage
    exit -1;
fi

if [ ! -e "$MODULE_PATH" ]; then
    echo "build_driver.sh: error: invalid module path $MODULE_PATH, exit"
    echo ""
    exit -1;
fi

if [ ! -e "$MODULE_PATH/BUILD.bazel" ]; then
    echo "build_driver.sh: error: BUILD.bazel file not found in $MODULE_PATH, exit"
    echo ""
    exit -1;
fi

if [ ! -e "kernel_platform/$MODULE_PATH" ]; then
    echo "build_driver.sh: error: there is no link of module path $MODULE_PATH, please build a full build first!"
    echo ""
    exit -1;
fi

if [ ! -e kernel_platform/tools/bazel ]; then
    echo "build_driver.sh: invalid working directory, exit"
    echo ""
    exit -1;
fi

MOTO_PRODUCT_BZL=kernel_platform/soc-repo/moto_product.bzl
if [ ! -e $MOTO_PRODUCT_BZL ]; then
    echo "build_driver.sh: moto_product.bzl doesn't exit, need to build the kernel and vendor.img first!"
    echo ""
    exit -1;
fi

#Add KERNEL_TARGET and KERNEL_VARIANT for kernel config to use
BOARD_KERNEL_TARGET=`grep build_target $MOTO_PRODUCT_BZL | cut -d'"' -f 2`
echo "BOARD_KERNEL_TARGET=$BOARD_KERNEL_TARGET"
BOARD_KERNEL_VARIANT=`grep build_variant $MOTO_PRODUCT_BZL | cut -d'"' -f 2`
echo "BOARD_KERNEL_VARIANT=$BOARD_KERNEL_VARIANT"
echo ""

cd kernel_platform

TOOLS_BAZEL=tools/bazel
MODULE_PATH=$(dirname $MODULE_PATH/a)
QCOM_BAZEL_TARGET_PREFIX=${BOARD_KERNEL_TARGET}_${BOARD_KERNEL_VARIANT}_
MODULE_TARGETS=`$TOOLS_BAZEL query "filter('${QCOM_BAZEL_TARGET_PREFIX}.*_makefiles', ${MODULE_PATH}:*)" 2> /dev/null`

if [ "x$MODULE_TARGETS" == "x" ]; then
    echo "build_driver.sh: there are some problem during seaching the module's build targets, exit"
    exit -2
fi

if [ "$?" != "0" ]; then
    echo ""
    echo "  ${final_module}.ko"
fi

menumodules final_module $DEFAULT_MODULE
echo "building module: $final_module"

#build the device driver
$TOOLS_BAZEL build $BAZEL_ARGS "${MODULE_PATH}:${QCOM_BAZEL_TARGET_PREFIX}${final_module}"

if [ "$?" = "0" ]; then
    echo ""
    cd ..
    OUTPUT_DRIVER_FULLNAME=kernel_platform/bazel-bin/$MODULE_PATH/${QCOM_BAZEL_TARGET_PREFIX}${final_module}/${final_module}.ko
    if [ -e $OUTPUT_DRIVER_FULLNAME ]; then
        echo "build_driver.sh: Successfully built driver: ${OUTPUT_DRIVER_FULLNAME}"
    else
        echo "build_driver.sh: Successfully built but cannot find the module: ${OUTPUT_DRIVER_FULLNAME}"
    fi
else
    echo "build_driver.sh: Failed to build driver ${final_module}.ko, exit"
    exit -2
fi
echo ""
