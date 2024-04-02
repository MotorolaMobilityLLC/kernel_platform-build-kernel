#!/usr/bin/env python
##=============================================================================
# Copyright (c) 2024, Motorola Mobility
#
# Creates the kernel protection mapping file in the appropriate format
# in the ANDROID_PRODUCT_OUT directory.
#
# argv[1]: path to System.map
# argv[2]: output path for the kernel protection map
##=============================================================================
import os
import sys
import re

RO_BOUNDS_RE = r'_stext|_etext|__hyp_rodata_end'
EXPECTED_ADDRESSES_LEN = 3
PROP_STRING_PREFIX = "KERN_EXTRA:rodata_bounds:"

def format_rodata_bounds(addresses, offset):
    return ','.join(['{0:016x}'.format(addr - offset) for addr in addresses])

def parse_system_map_to_kp_prop(path):
    '''Parses, System.map, a core output of the linux kernel and GKI API, which provides
    the physical addresses for each symbol in the kernel at link time. The System.map
    format is:
    <hex address> <type, i.e. text (t) or data (d)> <symbol name>
    As the bootloader will potentially add some offset to System.map addresses, but does
    not perform physical layout randomization, we can trust the offsets of this file.
    _text is used as a known location within the bootloader, but the offsets of other
    symbols used for kernel protection initialization may vary, so we calculate them
    '''
    textoff = None
    i = 0
    addresses = []
    with open(system_map) as fd:
        for l in fd:
            if re.match(r'.*\s_text$', l):
                if textoff:
                    raise Exception('Error: Multiple _text offsets parsed!')
                textoff = int(l.split()[0], 16)
            if re.match(r'.*\s(' + RO_BOUNDS_RE + r')$', l):
                addresses.append(int(l.split()[0], 16))

    if len(addresses) != EXPECTED_ADDRESSES_LEN:
        raise Exception('Error: incorrect number of offset addresses')

    rodata_bounds = format_rodata_bounds(addresses, textoff)
    prop_string = PROP_STRING_PREFIX + rodata_bounds
    return prop_string


# Parse system.map from the kernel build output directory into a
# kern_prot.map file
if __name__ == '__main__':
    system_map = sys.argv[1]
    prop_string = parse_system_map_to_kp_prop(system_map)
    out_f = sys.argv[2]
    print('{0}: writing {1}'.format(sys.argv[0], out_f))
    with open(out_f, 'w') as fd:
        fd.write(prop_string)

