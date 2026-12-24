#!/bin/bash

# Description:
#   Reads unattend.json (if present) and exposes every top-level
#   scalar as UNATTEND_<KEY>, e.g. "drive" -> $UNATTEND_DRIVE.
#   Missing file / key leaves the variable unset.

UNATTEND_FILE="${REPO_DIR:-.}/unattend.json"

if [[ -f "$UNATTEND_FILE" ]]; then
    unattend_vars=$(jq -r '
        to_entries[]
        | select(.value != null and (.value | type) != "object" and (.value | type) != "array")
        | select(.key | test("^[a-zA-Z_][a-zA-Z0-9_]*$"))
        | "UNATTEND_\(.key | ascii_upcase)=\(.value | @sh)"
    ' "$UNATTEND_FILE") || {
        echo "Error: $UNATTEND_FILE is not valid JSON." >&2
        exit 1
    }
    eval "$unattend_vars"
    unset unattend_vars
fi

