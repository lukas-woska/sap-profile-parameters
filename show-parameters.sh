#!/usr/bin/env bash
#
# Version: 1.3 (WIP)
# Purpose: Read SAP profile parameters from Linux, using a profile file,
#          SAPControl (SAP Start Service), or the SAP kernel tool sappfpar.
# Note:    Read-only. No profile changes, restart or password handling.
#          SAPControl and sappfpar are not guaranteed to show RZ11 runtime values.

show_help() {
    cat <<'HELP'
Usage:
  bash show-parameters.sh [--file] PROFILE [PARAMETER]
  bash show-parameters.sh --sapcontrol [SID INSTANCE [PARAMETER]]
  bash show-parameters.sh --sappfpar [SID INSTANCE [PROFILE [PARAMETER]]]

Modes:
  --file        Read explicit assignments from a profile file using AWK
                (also the default mode, compatible with previous versions).
  --sapcontrol  Query the local SAP Start Service using ParameterValue.
  --sappfpar    Evaluate a selected instance profile using the SAP kernel tool.

Arguments:
  SID           Three-character SAP system ID, e.g. DEV
  INSTANCE      Two-digit local instance number, e.g. 00
  PROFILE       Full path to an SAP profile file
  PARAMETER     Exact parameter name; leave empty to display all available
  -h, --help, /?   Show this help and exit

Examples:
  bash show-parameters.sh /usr/sap/DEV/SYS/profile/DEFAULT.PFL
  bash show-parameters.sh --sapcontrol DEV 00 rdisp/wp_no_dia
  bash show-parameters.sh --sapcontrol DEV 00
  bash show-parameters.sh --sappfpar DEV 00 /usr/sap/DEV/SYS/profile/DEV_D00_example rdisp/wp_no_dia
  bash show-parameters.sh --sappfpar

SAP modes prompt for SID, instance and parameter (arguments are defaults).
sappfpar also asks for the actual instance profile path.
Run SAP modes locally as the correct <sid>adm account.
Results may contain sensitive settings. Use RZ11 for live ABAP runtime values.
HELP
}

fail() {
    echo "ERROR: $*" >&2
    exit 1
}

invalid_arguments() {
    echo "$*" >&2
    show_help
    exit 2
}

# Parameter names are passed as plain arguments, never evaluated as shell code.
validate_parameter() {
    if [[ -n "$1" && ! "$1" =~ ^[[:alnum:]_][[:alnum:]_./-]*$ ]]; then
        invalid_arguments "Invalid SAP parameter name: $1"
    fi
}

# Ask for the exact local SAP target before contacting SAP or using sappfpar.
# Command-line arguments are only proposed defaults.
read_target() {
    [[ -t 0 ]] || fail "An interactive terminal is required for SAP modes."

    read -r -p "SAP SID [$1]: " sid || exit 1
    sid="${sid:-$1}"
    sid="${sid^^}"
    [[ "$sid" =~ ^[A-Z][A-Z0-9]{2}$ ]] || invalid_arguments "Invalid SID."

    read -r -p "Instance number [$2]: " instance || exit 1
    instance="${instance:-$2}"
    [[ "$instance" =~ ^[0-9]{2}$ ]] || invalid_arguments "Invalid instance number."

    expected_user="${sid,,}adm"
    [[ "$(id -un)" == "$expected_user" ]] ||
        fail "Log in as $expected_user and run this script again."
}

read_parameter() {
    read -r -p "Parameter (empty = all) [$1]: " parameter || exit 1
    parameter="${parameter:-$1}"
    validate_parameter "$parameter"
}

# Native SAP tools should normally be available in the SID administrator's PATH.
# Fall back to the standard shared kernel location for the selected SID.
find_sap_tool() {
    local tool="$1"
    local standard_path="/usr/sap/$sid/SYS/exe/run/$tool"

    if command -v "$tool" >/dev/null 2>&1; then
        command -v "$tool"
    elif [[ -x "$standard_path" ]]; then
        printf '%s\n' "$standard_path"
    else
        return 1
    fi
}

# Query the local SAP Start Service. First verify that the instance reports
# the requested SID; do not query other parameters if the target is wrong.
read_sapcontrol() {
    [[ $# -le 3 && $# -ne 1 ]] || invalid_arguments "Expected SID and instance together."
    read_target "${1:-}" "${2:-}"
    read_parameter "${3:-}"

    sapcontrol_bin=$(find_sap_tool sapcontrol) || fail "sapcontrol not found."
    if ! reported_sid=$("$sapcontrol_bin" -nr "$instance" -function ParameterValue SAPSYSTEMNAME); then
        fail "SAPControl cannot identify the instance. Check sapstartsrv and permissions."
    fi
    if ! grep -Fxq "$sid" <<< "$reported_sid"; then
        fail "SID not confirmed. Check the local host and instance number."
    fi

    echo "Source: SAP Start Service ($sid, instance $instance)" >&2
    echo "Note: dynamic ABAP runtime changes may not be reflected." >&2

    # SAPControl accepts an empty parameter to list all known name/value pairs.
    "$sapcontrol_bin" -nr "$instance" -function ParameterValue "$parameter"
    return $?
}

# Evaluate a profile with the SAP kernel's own parameter reader. This can
# resolve kernel defaults and profile references; it is not a live ABAP query.
read_sappfpar() {
    [[ $# -le 4 && $# -ne 1 ]] || invalid_arguments "Expected SID and instance together."
    read_target "${1:-}" "${2:-}"

    echo "Standard profile directory: /usr/sap/$sid/SYS/profile" >&2
    read -r -p "Full instance profile path [${3:-}]: " profile || exit 1
    profile="${profile:-${3:-}}"
    [[ "$profile" = /* && -f "$profile" && -r "$profile" ]] ||
        fail "Enter the full path of a readable instance profile."
    [[ "${profile##*/}" != DEFAULT.PFL ]] ||
        fail "Select the instance profile, not DEFAULT.PFL, for sappfpar."

    echo "Selected profile: $profile" >&2
    echo "Confirm that it belongs to $sid instance $instance." >&2
    read -r -p "Profile confirmed? [y/N]: " confirmed || exit 1
    [[ "$confirmed" == "y" || "$confirmed" == "Y" ]] || fail "Cancelled."

    read_parameter "${4:-}"
    sappfpar_bin=$(find_sap_tool sappfpar) || fail "sappfpar not found."

    # The 'all' option lists parameters and values; a named parameter
    # asks for its calculated value using the chosen profile and instance.
    echo "Source: sappfpar ($sid, instance $instance, $profile)" >&2
    "$sappfpar_bin" "${parameter:-all}" "pf=$profile" "nr=$instance" "name=$sid"
    return $?
}

# Original profile-file mode: read explicit assignments with AWK.
# No SAP service is contacted, and the profile is never modified.
read_profile() {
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

    validate_parameter "$parameter"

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

    return "$result"
}

# Choose the requested source. A plain profile path remains supported.
case "${1:-}" in
    -h|--help|'/?') show_help; exit 0 ;;
    --sapcontrol) shift; read_sapcontrol "$@" ;;
    --sappfpar) shift; read_sappfpar "$@" ;;
    --file) shift; read_profile "$@" ;;
    "") show_help; exit 2 ;;
    -*) invalid_arguments "Unknown option: $1" ;;
    *) read_profile "$@" ;;
esac
