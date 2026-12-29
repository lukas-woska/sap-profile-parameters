#!/usr/bin/env bash
# Read explicitly configured values, not effective runtime parameters.
set -euo pipefail

[[ $# -ge 1 && $# -le 2 ]] || { echo "Usage: bash $0 PROFILE [PARAMETER]" >&2; exit 2; }
profile=$1
key=${2:-}
[[ -f $profile && -r $profile ]] || { echo "Cannot read profile: $profile" >&2; exit 1; }
[[ -z $key || $key =~ ^[[:alnum:]_./-]+$ ]] || { echo "Invalid parameter name." >&2; exit 2; }

awk -v key="$key" '
    /^[[:space:]]*#/ { next }
    /^[[:space:]]*$/ { next }
    {
        i=index($0,"=")
        if (!i) next
        name=substr($0,1,i-1)
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
        if (key=="" || name==key) { print $0; found=1 }
    }
    END { if (key!="" && !found) exit 3 }
' "$profile"
