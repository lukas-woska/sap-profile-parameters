#!/usr/bin/env bash
#
# Version: 1.2 (WIP)
# Purpose: Display parameters explicitly defined in a SAP profile file.
# Usage:   bash show-parameters.sh PROFILE [PARAMETER]
# Note:    Read-only. Does not show calculated defaults or runtime changes.

show_help() {
    cat <<'HELP'
Usage: bash show-parameters.sh PROFILE [PARAMETER]

  PROFILE      Path to an instance profile or DEFAULT.PFL
  PARAMETER    Optional exact parameter name, e.g. rdisp/wp_no_dia
  -h, --help, /?   Show this help and exit

Examples:
  bash show-parameters.sh /path/to/DEFAULT.PFL
  bash show-parameters.sh /path/to/DEV_D00_example rdisp/wp_no_dia

Comments and empty lines are skipped. The profile is never modified.
Be careful when displaying profiles that contain sensitive information.
HELP
}

case "${1:-}" in
    -h|--help|'/?' )
        show_help
        exit 0
        ;;
esac

# The profile is required; the parameter name is optional.
if [[ $# -lt 1 || $# -gt 2 ]]; then
    show_help
    exit 2
fi

profile="$1"
parameter="${2:-}"

if [[ ! -f "$profile" || ! -r "$profile" ]]; then
    echo "Profile not found or not readable: $profile" >&2
    exit 1
fi

if [[ -n "$parameter" && ! "$parameter" =~ ^[[:alnum:]_./-]+$ ]]; then
    echo "Invalid SAP parameter name." >&2
    exit 2
fi

# AWK reads the profile line by line.
# Split at "=" to compare only the parameter name, not its value.
awk -F '=' -v parameter="$parameter" '
    /^[[:space:]]*#/ { next }  # Skip comments
    /^[[:space:]]*$/ { next }  # Skip empty lines
    NF < 2 { next }            # Skip lines without an assignment

    {
        name = $1
        gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)

        if (parameter == "" || name == parameter) {
            print $0
            found = 1
        }
    }

    END {
        if (parameter != "" && !found) {
            exit 3
        }
    }
' < "$profile"

result=$?
if [[ "$result" -eq 3 ]]; then
    echo "Parameter not explicitly defined in this profile: $parameter" >&2
elif [[ "$result" -ne 0 ]]; then
    echo "Unable to read profile (return code: $result)." >&2
fi

exit "$result"
