#!/bin/bash

# Description:
#   Prerequisite script that gets the desired hostname
#   and non-root username.

# Check for unattend var
if [[ -n "${UNATTEND_HOSTNAME:-}" ]]; then
    HOST_NAME="$UNATTEND_HOSTNAME"
    export HOST_NAME
fi
if [[ -n "${UNATTEND_USERNAME:-}" ]]; then
    USER_NAME="$UNATTEND_USERNAME"
    export USER_NAME
fi

# Interactively get hostname
if [[ -z  "$HOST_NAME" ]]; then
    while true; do
        read -p "Enter the desired hostname: " HOST_NAME || { echo "No input (EOF). Exiting." >&2; exit 1; }
        read -p "Is the hostname correct (y/n)? hostname: $HOST_NAME " yesno || { echo "No input (EOF). Exiting." >&2; exit 1; }
        case $yesno in
            [Yy]* )
                echo "Hostname set"
                export HOST_NAME
                break
            ;;
            [Nn]* )
                echo -e "\nTry again"
            ;;
            * ) echo "Enter either y or n";;
        esac
    done
fi

# Interactively get username
if [[ -z "$USER_NAME" ]]; then
    while true; do
        read -p "Enter the desired username: " USER_NAME || { echo "No input (EOF). Exiting." >&2; exit 1; }
        read -p "Is the username correct (y/n)? $USER_NAME " yesno || { echo "No input (EOF). Exiting." >&2; exit 1; }
        case $yesno in
            [Yy]* )
                echo "Username set"
                export USER_NAME
                break
            ;;
            [Nn]* )
                echo -e "\nTry again"
            ;;
            * ) echo "Enter either y or n";;
        esac
    done
fi

