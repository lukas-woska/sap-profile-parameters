# Display SAP profile parameters

[View script](show-parameters.sh) · [Back to README](README.md)

**Version:** 1.7 · **Status:** FIN (local validation passed)

## Purpose

Read SAP profile parameters from three sources without changing SAP configuration. File mode reads explicit assignments; SAPControl asks the local SAP Start Service; sappfpar evaluates a selected instance profile using the SAP kernel.

## Interactive quick start

Run on the local Linux SAP host:

```bash
./show-parameters.sh
```

The executable bit is stored in Git. If needed, use `chmod +x show-parameters.sh` to restore it, or use `bash show-parameters.sh`. Both open the action menu immediately. `./show-parameters.sh --menu` explicitly opens the same menu.

Illustrative output (not from an executed test):

```text
SAP Profile Parameters v1.7
---------------------------
1) SAPControl - SAP Start Service
2) sappfpar   - evaluate an instance profile
3) File       - explicit profile assignments (including DEFAULT.PFL)
4) Profile check - sappfpar check
5) Compare one parameter - file, kernel and SAPControl
6) Search parameter names in a profile
q) Quit
Select action [1]: 2
Local SAP instance candidates:
  1) DEV  D00        instance 00  [running sapstartsrv]
  2) DEV  ASCS01     instance 01  [registered in sapservices]
  m) Enter SID and instance manually
  q) Quit
Select instance []: 1
Selected: DEV instance 00 (D00)
Profiles for DEV, instance 00:
  1) /usr/sap/DEV/SYS/profile/DEV_D00_example [running sapstartsrv]
  m) Enter another full profile path
  q) Quit
Select profile [1]:
Selected profile: /usr/sap/DEV/SYS/profile/DEV_D00_example
Parameter (empty = all) []: rdisp/wp_no_dia
```

A single detected instance is preselected but still needs confirmation. Multiple instances must be selected by number. If discovery is incomplete, choose manual entry. When selecting a profile, the actual running sapstartsrv profile is preferred if unambiguous, then a single registered profile, then a single profile matching the local hostname. A sole candidate is also proposed. Multiple ambiguous profiles must be selected explicitly. The File mode also offers DEFAULT.PFL.

### What gets discovered automatically

| Source | What it tells us |
| --- | --- |
| /proc/PID/comm and cmdline | Detect local sapstartsrv processes and read their pf= argument. Host Agent host_profile is excluded. |
| /usr/sap/sapservices | Read registered instance profile references, including stopped instances. The file is never executed. |
| /usr/sap/SID/INSTANCE | Detect standard local instance directories as a fallback. |
| /usr/sap/SID/SYS/profile and /sapmnt/SID/profile | Find matching readable profile files, deduplicate symlinks with readlink -f, and offer DEFAULT.PFL in File mode. Shared profiles may belong to another host. |

Use `bash show-parameters.sh --list` to see the local instance candidates without contacting SAP. Discovery checks standard application/central services/standalone instance names, including D, DVEBMGS, J, JC, ASCS, SCS, ERS, gateway and Web Dispatcher variants. It excludes HANA HDB (different configuration tools). Linux procfs permissions, stale registration or directory entries, nonstandard paths/names and virtual hosts can limit detection. A running sapstartsrv does not mean the application processes are GREEN. No remote hosts are contacted and no start or stop action is performed.

## 1. Profile file (Linux / AWK)

```bash
bash show-parameters.sh PROFILE [PARAMETER]
```

| Argument | Meaning |
| --- | --- |
| PROFILE | Path to the profile file |
| PARAMETER | Optional exact parameter name |
| -h, --help, '/?' | Show the built-in help |

Display all assignments:

```bash
bash show-parameters.sh /path/to/DEFAULT.PFL
```

Find a specific parameter:

```bash
bash show-parameters.sh /path/to/DEV_D00_example rdisp/wp_no_dia
```

Example output (illustrative only):

```ini
rdisp/wp_no_dia = 10
```

## Commands explained

The script uses `awk -F '=' -v parameter="..."` to read the file. The `-F` flag separates the name and value at the equals sign, and `-v` passes the requested parameter into AWK. The script trims spaces from the name, ignores comments and empty lines, and prints the original matching assignments. It does not evaluate the contents as shell code.

## 2. SAPControl (local SAP Start Service)

Run as the correct SID administrator on the instance host. The SAP Start Service must be accessible and the requested web method must be permitted.

```bash
# One parameter
bash show-parameters.sh --sapcontrol DEV 00 rdisp/wp_no_dia

# All parameters known to SAP Start Service
bash show-parameters.sh --sapcontrol DEV 00

# Ask interactively for everything
bash show-parameters.sh --sapcontrol
```

Underlying commands:

```bash
sapcontrol -nr 00 -function ParameterValue SAPSYSTEMNAME
sapcontrol -nr 00 -function ParameterValue rdisp/wp_no_dia
sapcontrol -nr 00 -function ParameterValue ""
```

- `-nr` selects the local instance number.
- `-function ParameterValue` asks SAP Start Service for a parameter value.
- An empty parameter requests all known name/value pairs.
- The script first queries SAPSYSTEMNAME and checks the requested SID; it stops if the target cannot be confirmed.
- The output is not necessarily the current value in a running ABAP process; dynamic changes made via RZ11 may not be reflected.

## 3. sappfpar (SAP kernel tool)

Run as the correct SID administrator. The installed SAP kernel and readable instance profile are required. The menu discovers profiles automatically from the running service, registrations and standard directories. An explicit path or manual fallback is also supported. Confirm the selected file belongs to the intended SID and instance. Use the actual instance profile, not DEFAULT.PFL.

```bash
# A single parameter
bash show-parameters.sh --sappfpar DEV 00 /usr/sap/DEV/SYS/profile/DEV_D00_example rdisp/wp_no_dia

# All parameters (leave the parameter prompt empty)
bash show-parameters.sh --sappfpar DEV 00 /usr/sap/DEV/SYS/profile/DEV_D00_example

# Interactive mode
bash show-parameters.sh --sappfpar
```

Equivalent SAP commands (paths are examples):

```bash
sappfpar rdisp/wp_no_dia pf=/usr/sap/DEV/SYS/profile/DEV_D00_example nr=00 name=DEV
sappfpar all pf=/usr/sap/DEV/SYS/profile/DEV_D00_example nr=00 name=DEV
```

- `pf=` selects the instance profile.
- `nr=` specifies the instance number.
- `name=` specifies the SAP system ID.
- `all` prints available parameters and their values.
- sappfpar evaluates the profile using the installed kernel; results can include defaults and substitutions, but do not reflect live dynamic ABAP changes.

Native SAP modes require confirmation of the selected SID and instance, and prompt for the parameter before querying SAP tools. Explicit arguments supply defaults; using a mode without arguments opens the discovery menu. They use the tool from PATH or /usr/sap/SID/SYS/exe/run if not found. The script does not use sudo, credentials or remote hosts.

## 4. Profile validation (sappfpar check)

```bash
bash show-parameters.sh --check
# Optional explicit defaults
bash show-parameters.sh --check DEV 00 /usr/sap/DEV/SYS/profile/DEV_D00_example
```

Underlying command:

```bash
sappfpar check pf=/usr/sap/DEV/SYS/profile/DEV_D00_example nr=00 name=DEV
```

The check uses the selected instance profile and the installed kernel. It shows the full native report, including profile errors and warnings and, where supported, memory and swap requirement estimates. Available checks vary by SAP kernel release and instance type. Depending on the version, duplicate definitions, unknown or obsolete parameters and formula-based settings may also be reported. The script prints the tool return code but does not claim that zero alone means the profile is valid. Review the report and use RZ10 where appropriate. No correction, profile change, restart or swap adjustment is made.

## 5. Compare one parameter

```bash
bash show-parameters.sh --compare
bash show-parameters.sh --compare DEV 00 /usr/sap/DEV/SYS/profile/DEV_D00_example rdisp/wp_no_dia
```

After target and profile confirmation, enter an exact parameter name. Four labeled sections display:

1. Explicit assignments in DEFAULT.PFL alongside the selected instance profile.
2. Explicit assignments in the selected instance profile.
3. Evaluated value from sappfpar.
4. ParameterValue from SAP Start Service (after SID verification).

The result preserves native output and multiple explicit definitions. It is not a normalized numerical comparison: a parameter can be absent from files but defined by the kernel, and SAP Start Service values may differ. If DEFAULT.PFL is not readable beside the chosen profile or a native command is unavailable, the remaining sources are still shown. The comparison returns 1 if any source fails or is unavailable; an absent explicit assignment alone is not an error. For current dynamic ABAP values use RZ11.

## 6. Search parameter names

```bash
bash show-parameters.sh --search
```

Choose the detected instance and a readable profile, including DEFAULT.PFL, then enter a fragment such as `rdisp/`, `abap/` or `memory`. AWK matches the name before =, case-insensitively, using a literal substring. It does not search the values or interpret regular expressions; output preserves the matching assignments. No match returns 3. SAP Start Service is not contacted.

## Return codes

| Code | Meaning |
| --- | --- |
| 0 | Completed successfully |
| 1 | Profile unavailable or unreadable |
| 2 | Invalid arguments |
| 3 | Requested parameter not explicitly defined |
 
These codes describe the file reader. Native SAP tool failures are passed through (their return codes are tool-specific). A failed target check or cancelled prompt exits with 1.

## Limitations and good practice

File mode only reads explicitly configured assignments. SAPControl exposes values known to SAP Start Service; sappfpar evaluates a profile from disk. These sources may disagree after profile edits or dynamic changes. Use RZ11 or RSPFPAR for active ABAP runtime values; use RZ10 to review maintained profiles. Do not commit real profiles or publish their output. No automatic backup or space check is necessary because the script writes no files.

### SAP references

- [SAP Help — Checking the Configuration of SAP Memory Management](https://help.sap.com/docs/ABAP_PLATFORM_NEW/f146e75588924fa4987b6c8f1a7a8c7e/f0c4a72101be4425b6bd0bbfefd736f5.html)
- [SAP Support — sappfpar check option reviewed](https://help.sap.com/docs/SUPPORT_CONTENT/si/3362958716.html)

- [SAP Help — registered instance agents and sapservices profile arguments](https://help.sap.com/docs/SLTOOLSET/39c32e9783f6439e871410848f61544c/764ba8ca8678499cb42f3e4173902f28.html)

- [SAP KBA 2505763 — How to check parameter value without RZ11](https://userapps.support.sap.com/sap/support/knowledge/en/2505763)
- [SAP Learning — Configuring SAP Systems via Profile Parameters](https://learning.sap.com/courses/technical-implementation-and-operation-i-of-sap-s-4hana-and-sap-business-suite/configuring-sap-systems-via-profile-parameters)
- [SAPControl Web Service interface — ParameterValue](https://assets.cdn.sap.com/sapcom/docs/2016/09/0a40e60d-8b7c-0010-82c7-eda71af511fa.pdf)

## Local validation

26 checks passed on a local Linux Bash environment. Tests used sample profiles, a temporary discovery filesystem with simulated procfs and sapservices entries, and mock SAPControl/sappfpar executables. No actual SAP system was contacted.

| Area | Result |
| --- | --- |
| Bash syntax, all three help options, invalid options and no-TTY handling | Pass |
| File reading, exact match, missing file/parameter, invalid input | Pass |
| Default menu and explicit menu, automatic instance/profile selection | Pass |
| SAPControl single/all parameters, wrong SID and wrong OS user rejection | Pass (mock) |
| sappfpar evaluation, profile check and nonzero check return code | Pass (mock) |
| Four-source comparison and graceful SAPControl failure | Pass (mock) |
| Case-insensitive parameter-name search and no matches | Pass |

FIN means the script is complete for this release and passed local checks. The SAP-native integration is not certified: real output formats, SAP permissions, installed kernel behavior and landscape-specific discovery still require a non-production SAP validation.

## Visual walkthrough

- [Workflow diagram](assets/sap-profile-parameters-roadmap.png) — launch, action selection, local discovery, target confirmation and all six read-only actions.
- [Terminal demonstration (14-second GIF)](assets/sap-profile-parameters-demo.gif) — captured from the guided comparison flow of the v1.7 script using an isolated Linux test fixture, fictitious profile data and mock SAP executables. The displayed paths are normalized to standard SAP paths for readability.
- [Testing notes](TESTING.md) — passed local checks and the pending live SAP integration checklist.
