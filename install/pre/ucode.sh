#!/bin/bash

# Description:
#   Prerequisite script that gets the ucode package name.

vendor=$(lscpu | awk '/Vendor ID/ {print $3}')
if [ "$vendor" == "AuthenticAMD" ]; then
    CPU_UCODE="amd-ucode"
else
    CPU_UCODE="intel-ucode"
fi
export CPU_UCODE
