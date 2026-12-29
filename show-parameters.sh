#!/usr/bin/env bash
#
# Version: 1.7 (FIN)
# Validation: Local Bash checks passed; SAP calls verified with mocks only.
# Start:   ./show-parameters.sh (interactive menu by default).
# Purpose: Read SAP profile parameters from Linux, using a profile file,
#          SAPControl (SAP Start Service), or the SAP kernel tool sappfpar.
# Note:    Read-only. No profile changes, restart or password handling.
#          SAPControl and sappfpar are not guaranteed to show RZ11 runtime values.

show_help() {
    cat <<'HELP'
Usage:
  ./show-parameters.sh                        # interactive action menu (default)
  bash show-parameters.sh                    # same menu
  ./show-parameters.sh --menu                  # explicitly open the menu
  bash show-parameters.sh --list             # list detected local instances
  bash show-parameters.sh [--file] PROFILE [PARAMETER]
  bash show-parameters.sh --sapcontrol [SID INSTANCE [PARAMETER]]
  bash show-parameters.sh --sappfpar [SID INSTANCE [PROFILE [PARAMETER]]]
  bash show-parameters.sh --check [SID INSTANCE [PROFILE]]
  bash show-parameters.sh --compare [SID INSTANCE [PROFILE [PARAMETER]]]
  bash show-parameters.sh --search

Modes:
  No arguments  Show the action menu, then discover local SAP instances.
  --menu        Open the same interactive menu explicitly.
  --list        List local instance candidates without querying SAP.
  --file        Read explicit assignments from a profile file using AWK
                (plain profile paths remain compatible with previous versions).
  --sapcontrol  Query the local SAP Start Service using ParameterValue.
  --sappfpar    Evaluate a selected instance profile using the SAP kernel tool.
  --check       Validate an instance profile with sappfpar check.
                Alias: --sappfpar-check.
  --compare     Show one parameter from DEFAULT.PFL, instance profile,
                sappfpar and SAP Start Service, with each source labeled.
  --search      Search the selected profile by parameter name fragment.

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
  bash show-parameters.sh --check
  bash show-parameters.sh --compare
  bash show-parameters.sh --search

Choose an action first. The script then detects local instances and suggests
readable profile paths. No SAP query is performed before target selection.
Confirm the target; ambiguous and nonstandard paths need manual selection.
Explicit SAP mode arguments remain supported as interactive defaults.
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
}

# SAP native queries must run under the selected SID administrator.
require_sid_user() {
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
    require_sid_user
    read_parameter "${3:-}"
    query_sapcontrol
}

query_sapcontrol() {
    sapcontrol_bin=$(find_sap_tool sapcontrol) || { echo "ERROR: sapcontrol not found." >&2; return 1; }
    if ! reported_sid=$("$sapcontrol_bin" -nr "$instance" -function ParameterValue SAPSYSTEMNAME); then
        echo "ERROR: SAPControl cannot identify the instance. Check sapstartsrv and permissions." >&2
        return 1
    fi
    if ! grep -Fxq "$sid" <<< "$reported_sid"; then
        echo "ERROR: SID not confirmed. Check the local host and instance number." >&2
        return 1
    fi

    echo "Source: SAP Start Service ($sid, instance $instance)" >&2
    echo "Note: dynamic ABAP runtime changes may not be reflected." >&2

    # SAPControl accepts an empty parameter to list all known name/value pairs.
    "$sapcontrol_bin" -nr "$instance" -function ParameterValue "$parameter"
    return $?
}

# Evaluate a profile with the SAP kernel's own parameter reader. This can
# resolve kernel defaults and profile references; it is not a live ABAP query.
select_native_profile() {
    read_target "${1:-}" "${2:-}"

    require_sid_user
    if [[ -z "${3:-}" ]]; then
        role=""
        discover_instances
        choose_profile sappfpar
    else
        read -r -p "Full instance profile path [$3]: " profile || exit 1
        profile="${profile:-$3}"
    fi
    [[ "$profile" = /* && -f "$profile" && -r "$profile" ]] ||
        fail "Enter the full path of a readable instance profile."
    [[ "${profile##*/}" != DEFAULT.PFL ]] ||
        fail "Select the instance profile, not DEFAULT.PFL, for sappfpar."

    echo "Selected profile: $profile" >&2
    echo "Confirm that it belongs to $sid instance $instance." >&2
    read -r -p "Profile confirmed? [y/N]: " confirmed || exit 1
    [[ "$confirmed" == "y" || "$confirmed" == "Y" ]] || fail "Cancelled."
}

read_sappfpar() {
    [[ $# -le 4 && $# -ne 1 ]] || invalid_arguments "Expected SID and instance together."
    select_native_profile "$@"
    read_parameter "${4:-}"
    query_sappfpar
}

query_sappfpar() {
    sappfpar_bin=$(find_sap_tool sappfpar) || { echo "ERROR: sappfpar not found." >&2; return 1; }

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


# Validate the selected instance profile using the kernel's own checks.
# Keep the entire report: its warnings/errors and memory estimates depend
# on the installed kernel and are not reliably inferred from exit code alone.
check_profile() {
    local sappfpar_bin result
    sappfpar_bin=$(find_sap_tool sappfpar) || fail "sappfpar not found."

    echo "Profile check: $sid instance $instance" >&2
    echo "Profile: $profile" >&2
    "$sappfpar_bin" check "pf=$profile" "nr=$instance" "name=$sid"
    result=$?
    echo "sappfpar check return code: $result" >&2
    echo "Review the full report, including warnings, errors and memory estimates." >&2
    return "$result"
}

read_check() {
    [[ $# -le 3 && $# -ne 1 ]] || invalid_arguments "Expected SID and instance together."
    select_native_profile "$@"
    check_profile
}

# One parameter is required for comparison, unlike the all-parameters mode.
read_compare_parameter() {
    while true; do
        read -r -p "Exact parameter name [$1]: " parameter || exit 1
        parameter="${parameter:-$1}"
        [[ -n "$parameter" ]] || { echo "Enter a parameter name." >&2; continue; }
        validate_parameter "$parameter"
        # sappfpar interprets these words as operation names, not parameters.
        case "$parameter" in
            all|check) echo "Enter an actual parameter name." >&2 ;;
            *) return ;;
        esac
    done
}

# Display explicit assignments without a missing parameter being treated as
# a failure. The subshell keeps the selected instance profile unchanged.
compare_file() {
    local file="$1" result
    if [[ ! -f "$file" || ! -r "$file" ]]; then
        echo "Unavailable: $file"
        return 1
    fi
    ( read_profile "$file" "$parameter" )
    result=$?
    if [[ "$result" -eq 3 ]]; then
        echo "Not explicitly configured in this file."
        return 0
    fi
    return "$result"
}

# Show each source separately. Keep the native output, because the tools
# do not use a universal format and may expose different parameter values.
# An unavailable source must not prevent the remaining checks.
compare_parameter() {
    local default_profile="${profile%/*}/DEFAULT.PFL" failures=0
    echo "Parameter: $parameter ($sid instance $instance)"
    echo
    echo "=== DEFAULT.PFL (explicit assignment) ==="
    echo "$default_profile"
    compare_file "$default_profile" || ((failures+=1))
    echo
    echo "=== Instance profile (explicit assignment) ==="
    echo "$profile"
    compare_file "$profile" || ((failures+=1))
    echo
    echo "=== sappfpar (evaluated profile) ==="
    query_sappfpar || { echo "sappfpar query unavailable or failed." >&2; ((failures+=1)); }
    echo
    echo "=== SAPControl (SAP Start Service) ==="
    query_sapcontrol || { echo "SAPControl query unavailable or failed." >&2; ((failures+=1)); }
    echo
    echo "Comparison is read-only. Differences are not automatically errors."
    echo "For dynamic ABAP runtime values, check RZ11 on the selected instance."
    if (( failures > 0 )); then
        echo "$failures source(s) unavailable or failed." >&2
        return 1
    fi
    return 0
}

read_compare() {
    [[ $# -le 4 && $# -ne 1 ]] || invalid_arguments "Expected SID and instance together."
    select_native_profile "$@"
    read_compare_parameter "${4:-}"
    compare_parameter
}

# Search parameter names, not their values. A literal case-insensitive
# substring (e.g. rdisp/ or memory) is easier than an exact name.
search_profile() {
    local fragment result
    read -r -p "Parameter name contains (e.g. rdisp/): " fragment || exit 1
    [[ -n "$fragment" ]] || invalid_arguments "Enter a non-empty search fragment."
    [[ "$fragment" =~ ^[[:alnum:]_./-]+$ ]] || invalid_arguments "Invalid search fragment."
    [[ -f "$profile" && -r "$profile" ]] || fail "Profile is not readable."
    echo "Searching parameter names in $profile" >&2
    awk -F '=' -v fragment="$fragment" '
        /^[[:space:]]*#/ || /^[[:space:]]*$/ || NF < 2 { next }
        {
            name = $1
            gsub(/^[[:space:]]+|[[:space:]]+$/, "", name)
            if (index(tolower(name), tolower(fragment))) {
                print $0
                found = 1
            }
        }
        END { if (!found) exit 3 }
    ' < "$profile"
    result=$?
    if [[ "$result" -eq 3 ]]; then
        echo "No matching parameter names." >&2
    fi
    return "$result"
}

# Discovery is local and read-only. The instance list is based on actual
# sapstartsrv processes, registered services and local instance directories.
# Shared profile files alone are not evidence of a local instance.
targets=()
profile_paths=()
profile_sources=()

add_target() {
    local system="$1" role="$2" source="$3" entry
    for entry in "${targets[@]}"; do
        [[ "$entry" == "$system|$role|"* ]] && return 0
    done
    targets+=("$system|$role|$source")
}

# Recognize common SAP application, central services and standalone
# instance directory names. HANA HDB instances use other configuration tools.
is_instance_name() {
    [[ "$1" =~ ^(D|DVEBMGS|J|JC|ASCS|SCS|ERS|G|GW|W|WD|WDP)[0-9]{2}$ ]]
}

# Extract SID and instance name from a standard SAP instance profile filename.
# Keep the original display path, but deduplicate aliases to the same file.
add_service_profile() {
    local path="$1" source="$2" filename system role existing resolved
    filename="${path##*/}"
    [[ "$filename" =~ ^([A-Z][A-Z0-9]{2})_([A-Z][A-Z0-9]*)_.+$ ]] || return 0
    system="${BASH_REMATCH[1]}"
    role="${BASH_REMATCH[2]}"
    is_instance_name "$role" || return 0

    add_target "$system" "$role" "$source"
    [[ "$path" == /* && -f "$path" && -r "$path" ]] || return 0
    resolved=$(readlink -f -- "$path") || return 0
    for existing in "${profile_paths[@]}"; do
        [[ "$(readlink -f -- "$existing")" == "$resolved" ]] && return 0
    done
    profile_paths+=("$path")
    profile_sources+=("$source")
}

discover_instances() {
    local proc name arg line path system_dir system instance_dir role
    local registration_pattern='[[:space:]]pf=([^[:space:];]+)'

    targets=()
    profile_paths=()
    profile_sources=()

    # /proc contains the real arguments of local running processes.
    # Only sapstartsrv and its pf= argument are examined; the Host Agent's
    # host_profile is ignored because it is not an application instance.
    for proc in /proc/[0-9]*; do
        [[ -r "$proc/comm" && -r "$proc/cmdline" ]] || continue
        { IFS= read -r name < "$proc/comm"; } 2>/dev/null || continue
        [[ "$name" == sapstartsrv ]] || continue
        while IFS= read -r -d '' arg; do
            if [[ "$arg" == pf=* ]]; then
                add_service_profile "${arg#pf=}" "running sapstartsrv"
            fi
        done < "$proc/cmdline" 2>/dev/null
    done

    # sapservices is a registration file, not proof that SAP is running.
    # Read its standard pf= entries as text. NEVER source or execute it.
    if [[ -r /usr/sap/sapservices ]]; then
        while IFS= read -r line || [[ -n "$line" ]]; do
            [[ "$line" =~ ^[[:space:]]*# || "$line" != *sapstartsrv* ]] && continue
            if [[ "$line" =~ $registration_pattern ]]; then
                path="${BASH_REMATCH[1]}"
                # Accept the usual unquoted or simply quoted paths.
                path="${path#\"}"; path="${path%\"}"
                path="${path#\'}"; path="${path%\'}"
                add_service_profile "$path" "registered in sapservices"
            fi
        done < /usr/sap/sapservices
    fi

    # A local instance directory is a useful fallback even when SAP is down.
    # A directory can be stale; confirm the target before querying SAP.
    for system_dir in /usr/sap/[A-Z][A-Z0-9][A-Z0-9]; do
        [[ -d "$system_dir" ]] || continue
        system="${system_dir##*/}"
        for instance_dir in "$system_dir"/*; do
            [[ -d "$instance_dir" ]] || continue
            role="${instance_dir##*/}"
            is_instance_name "$role" && add_target "$system" "$role" "local directory"
        done
    done
}

list_instances() {
    local entry system role source index=0
    echo "Local SAP instance candidates:"
    for entry in "${targets[@]}"; do
        IFS='|' read -r system role source <<< "$entry"
        ((index+=1))
        printf '  %d) %s  %-10s instance %s  [%s]\n' \
            "$index" "$system" "$role" "${role: -2}" "$source"
    done
    [[ "$index" -gt 0 ]] || echo "  No standard local instance detected."
}

# A single discovered instance is offered as the default. With several,
# require an explicit choice, so a different SID is never chosen silently.
choose_instance() {
    local choice default="" entry source
    [[ -t 0 ]] || fail "An interactive terminal is required for the menu."
    discover_instances
    list_instances >&2
    echo "  m) Enter SID and instance manually" >&2
    echo "  q) Quit" >&2

    if [[ "${#targets[@]}" -eq 1 ]]; then default=1; fi
    while true; do
        read -r -p "Select instance [$default]: " choice || exit 1
        choice="${choice:-$default}"
        case "$choice" in
            q|Q) exit 0 ;;
            m|M) read_target "" ""; role=""; return ;;
        esac
        if [[ "$choice" =~ ^[1-9][0-9]{0,3}$ ]] &&
           (( choice <= ${#targets[@]} )); then
            entry="${targets[choice-1]}"
            IFS='|' read -r sid role source <<< "$entry"
            instance="${role: -2}"
            return
        fi
        echo "Choose one of the listed numbers, m or q." >&2
    done
}

# Search for readable profile files of the chosen SID and instance.
# First prefer the actual sapstartsrv pf= path, then registrations.
# Shared directory matches are candidates only; they may belong to a
# different physical or virtual host, so the operator confirms the path.
choose_profile() {
    local mode="$1" path filename i choice default=""
    local local_host local_short profile_host local_matches=0 local_index=""
    local_host=$(hostname 2>/dev/null)
    local_short="${local_host%%.*}"
    local -a candidates=() labels=()
    local -a roots=("/usr/sap/$sid/SYS/profile" "/sapmnt/$sid/profile")

    # Helper shares the candidate and label arrays of this function.
    add_profile_candidate() {
        local file="$1" description="$2" canonical previous
        [[ -f "$file" && -r "$file" ]] || return 0
        canonical=$(readlink -f -- "$file") || return 0
        for previous in "${candidates[@]}"; do
            [[ "$(readlink -f -- "$previous")" == "$canonical" ]] && return 0
        done
        candidates+=("$file")
        labels+=("$description")
    }

    matches_target() {
        local file="${1##*/}"
        if [[ -n "$role" ]]; then
            [[ "$file" == "${sid}_${role}_"* ]]
        else
            [[ "$file" =~ ^${sid}_([A-Z][A-Z0-9]*${instance})_.+$ ]] &&
                is_instance_name "${BASH_REMATCH[1]}"
        fi
    }

    for i in "${!profile_paths[@]}"; do
        path="${profile_paths[i]}"
        matches_target "$path" && add_profile_candidate "$path" "${profile_sources[i]}"
    done

    # Glob only the two standard profile directories, not the whole server.
    # Standard filenames without backup suffixes are shown as candidates.
    for path in "${roots[@]}"; do
        for filename in "$path"/"${sid}_"*; do
            [[ "${filename##*/}" =~ ^[A-Z0-9_][A-Za-z0-9_.-]*$ ]] || continue
            case "${filename##*/}" in
                *.bak|*.old|*.orig|*.save|*.backup|*.bkp|*.tmp|*.new|*.BAK|*.OLD|*.[0-9][0-9][0-9]) continue ;;
            esac
            if matches_target "$filename"; then
                profile_host="${filename##*/}"
                profile_host="${profile_host#${sid}_}"
                profile_host="${profile_host#*_}"
                if [[ -n "$local_host" && ( "$profile_host" == "$local_host" || "$profile_host" == "$local_short" ) ]]; then
                    add_profile_candidate "$filename" "matches local hostname; confirm"
                else
                    add_profile_candidate "$filename" "shared profile; confirm host"
                fi
            fi
        done
        if [[ "$mode" == file ]]; then
            add_profile_candidate "$path/DEFAULT.PFL" "system default profile"
        fi
    done

    echo "Profiles for $sid, instance $instance:" >&2
    for i in "${!candidates[@]}"; do
        printf '  %d) %s [%s]\n' "$((i+1))" "${candidates[i]}" "${labels[i]}" >&2
    done
    echo "  m) Enter another full profile path" >&2
    echo "  q) Quit" >&2

    # Prefer one running-service profile, then one registered profile,
    # then one matching local hostname. Always require operator confirmation.
    if [[ "${#candidates[@]}" -eq 1 ]]; then
        default=1
    elif [[ "${labels[0]:-}" == "running sapstartsrv" &&
            "${labels[1]:-}" != "running sapstartsrv" ]]; then
        default=1
    elif [[ "${labels[0]:-}" == "registered in sapservices" &&
            "${labels[1]:-}" != "registered in sapservices" ]]; then
        default=1
    elif [[ "${labels[0]:-}" != "running sapstartsrv" &&
            "${labels[0]:-}" != "registered in sapservices" ]]; then
        for i in "${!labels[@]}"; do
            if [[ "${labels[i]}" == "matches local hostname; confirm" ]]; then
                ((local_matches+=1))
                local_index=$((i+1))
            fi
        done
        [[ "$local_matches" -eq 1 ]] && default="$local_index"
    fi
    while true; do
        read -r -p "Select profile [$default]: " choice || exit 1
        choice="${choice:-$default}"
        case "$choice" in
            q|Q) exit 0 ;;
            m|M)
                read -r -p "Full profile path: " profile || exit 1
                [[ "$profile" == /* && -f "$profile" && -r "$profile" ]] ||
                    { echo "Enter a readable absolute path." >&2; continue; }
                ;;
            *)
                if [[ "$choice" =~ ^[1-9][0-9]{0,3}$ ]] &&
                   (( choice <= ${#candidates[@]} )); then
                    profile="${candidates[choice-1]}"
                else
                    echo "Choose a listed number or enter a path." >&2
                    continue
                fi
                ;;
        esac
        if [[ "$mode" == sappfpar && "${profile##*/}" == DEFAULT.PFL ]]; then
            echo "sappfpar requires an instance profile, not DEFAULT.PFL." >&2
            continue
        fi
        echo "Selected profile: $profile" >&2
        return
    done
}

# Display the main menu before scanning the host. This helps the operator
# choose what to do without having to know command-line options.
interactive_menu() {
    local mode="${1:-}" choice

    [[ -t 0 ]] || fail "An interactive terminal is required for the menu."

    # Explicit options already select a mode; no arguments open this menu.
    if [[ -z "$mode" ]]; then
        echo "SAP Profile Parameters v1.7" >&2
        echo "---------------------------" >&2
        echo "1) SAPControl - SAP Start Service" >&2
        echo "2) sappfpar   - evaluate an instance profile" >&2
        echo "3) File       - explicit profile assignments (including DEFAULT.PFL)" >&2
        echo "4) Profile check - sappfpar check" >&2
        echo "5) Compare one parameter - file, kernel and SAPControl" >&2
        echo "6) Search parameter names in a profile" >&2
        echo "q) Quit" >&2

        while true; do
            read -r -p "Select action [1]: " choice || exit 1
            case "${choice:-1}" in
                1) mode=sapcontrol; break ;;
                2) mode=sappfpar; break ;;
                3) mode='file'; break ;;
                4) mode=check; break ;;
                5) mode=compare; break ;;
                6) mode=search; break ;;
                q|Q) exit 0 ;;
                *) echo "Choose 1 through 6." >&2 ;;
            esac
        done
    fi

    # Only now discover the local instances and ask for target confirmation.
    # This also makes quitting from the opening menu immediate.
    choose_instance
    echo "Selected: $sid instance $instance (${role:-manual})" >&2

    # Each action has its own clearly defined workflow.
    # File and search need only read access. Native SAP modes use <sid>adm.
    case "$mode" in
        sapcontrol)
            require_sid_user
            read_parameter ""
            query_sapcontrol
            ;;
        sappfpar)
            require_sid_user
            choose_profile sappfpar
            read_parameter ""
            query_sappfpar
            ;;
        file)
            choose_profile file
            read_parameter ""
            read_profile "$profile" "$parameter"
            ;;
        check)
            require_sid_user
            choose_profile sappfpar
            check_profile
            ;;
        compare)
            require_sid_user
            choose_profile sappfpar
            read_compare_parameter ""
            compare_parameter
            ;;
        search)
            choose_profile file
            search_profile
            ;;
    esac
}

# Entry point: no arguments means the interactive menu.
# The --help and --list options never open the interactive menu.
# Existing explicit options and plain profile paths remain compatible.
case "${1:-}" in
    -h|--help|'/?')
        show_help
        exit 0
        ;;
    --menu)
        [[ $# -eq 1 ]] || invalid_arguments "Use --menu without arguments."
        interactive_menu
        ;;
    --list)
        [[ $# -eq 1 ]] || invalid_arguments "Unexpected arguments."
        discover_instances
        list_instances
        ;;
    --sapcontrol)
        shift
        if [[ $# -eq 0 ]]; then
            interactive_menu sapcontrol
        else
            read_sapcontrol "$@"
        fi
        ;;
    --sappfpar)
        shift
        if [[ $# -eq 0 ]]; then
            interactive_menu sappfpar
        else
            read_sappfpar "$@"
        fi
        ;;
    --check|--sappfpar-check)
        shift
        if [[ $# -eq 0 ]]; then
            interactive_menu check
        else
            read_check "$@"
        fi
        ;;
    --compare)
        shift
        if [[ $# -eq 0 ]]; then
            interactive_menu compare
        else
            read_compare "$@"
        fi
        ;;
    --search)
        [[ $# -eq 1 ]] || invalid_arguments "Use --search without arguments."
        interactive_menu search
        ;;
    --file)
        shift
        read_profile "$@"
        ;;
    "")
        interactive_menu
        ;;
    -*)
        invalid_arguments "Unknown option: $1"
        ;;
    *)
        read_profile "$@"
        ;;
esac
