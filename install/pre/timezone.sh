#!/bin/bash

# Description:
#   Prerequisite script that determines the system timezone:
#   unattend.json -> IP geolocation -> default.

# Check unattend var
if [[ -n "${UNATTEND_TIMEZONE:-}" ]]; then
    if timedatectl list-timezones | grep -Fxq "$UNATTEND_TIMEZONE"; then
        echo "Unattend timezone: $UNATTEND_TIMEZONE"
        TIMEZONE="$UNATTEND_TIMEZONE"
        export TIMEZONE
        return
    fi
    echo "Warning: unattend timezone '$UNATTEND_TIMEZONE' is not valid; falling back to IP geolocation."
fi

# Get timezone with IP API
api_timezone=$(curl -fsS --max-time 5 https://ipapi.co/timezone 2>/dev/null) || api_timezone=""
if [[ -n "$api_timezone" ]] && timedatectl list-timezones | grep -Fxq "$api_timezone"; then
    echo "IP API timezone: $api_timezone"
    TIMEZONE="$api_timezone"
    unset api_timezone
    return
fi
unset api_timezone

# Default
TIMEZONE="America/New_York"
export TIMEZONE
