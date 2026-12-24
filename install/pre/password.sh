#!/bin/bash

# Description:
#   Prerequisite script that sets the root and user account
#   passwords, either from unattend.json or interactively.
#   Must be sourced after name.sh (uses $USER_NAME in prompts).

# Check for unattend vars
if [[ -n "${UNATTEND_ROOT:-}" ]]; then
    ROOT_PASS="$UNATTEND_ROOT"
fi

if [[ -n "${UNATTEND_USER:-}" ]]; then
    USER_PASS="$UNATTEND_USER"
fi

# Interactively get root password
if [[ -z "${ROOT_PASS:-}" ]]; then
    while true; do
        read -s -p "Enter root password: " ROOT_PASS || { echo "No input (EOF). Exiting." >&2; exit 1; }
        echo
        if [ -z "$ROOT_PASS" ]; then
            echo "Password cannot be empty. Try again."
            continue
        fi
        read -s -p "Confirm root password: " ROOT_PASS_CONFIRM || { echo "No input (EOF). Exiting." >&2; exit 1; }
        echo
        if [ "$ROOT_PASS" == "$ROOT_PASS_CONFIRM" ]; then
            unset ROOT_PASS_CONFIRM
            echo "Root passwords match."
            break
        fi
        echo "Passwords do not match. Try again."
    done
fi

# Interactively get user password
if [[ -z "${USER_PASS:-}" ]]; then
    while true; do
        read -s -p "Enter ${USER_NAME:-user} password: " USER_PASS || { echo "No input (EOF). Exiting." >&2; exit 1; }
        echo
        if [ -z "$USER_PASS" ]; then
            echo "Password cannot be empty. Try again."
            continue
        fi
        read -s -p "Confirm ${USER_NAME:-user} password: " USER_PASS_CONFIRM || { echo "No input (EOF). Exiting." >&2; exit 1; }
        echo
        if [ "$USER_PASS" == "$USER_PASS_CONFIRM" ]; then
            unset USER_PASS_CONFIRM
            echo "User passwords match"
            break
        fi
        echo "Passwords do not match. Try again."
    done
fi

