# Display SAP profile parameters

[View script](show-parameters.sh) · [Back to README](README.md)

**Version:** 1.3 · **Status:** WIP

## Purpose

Read SAP profile parameters from three sources without changing SAP configuration. File mode reads explicit assignments; SAPControl asks the local SAP Start Service; sappfpar evaluates a selected instance profile using the SAP kernel.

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

Run as the correct SID administrator. The installed SAP kernel and readable instance profile are required. The script asks for the full profile path; it suggests /usr/sap/SID/SYS/profile but permits a different location, such as /sapmnt/SID/profile. Confirm the selected file belongs to the intended SID and instance. Use the actual instance profile, not DEFAULT.PFL.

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

Both SAP modes ask for SID, instance and parameter before calling SAP tools. Arguments supply defaults only. They use the tool from PATH or /usr/sap/SID/SYS/exe/run if not found. The script does not use sudo, credentials or remote hosts.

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

- [SAP KBA 2505763 — How to check parameter value without RZ11](https://userapps.support.sap.com/sap/support/knowledge/en/2505763)
- [SAP Learning — Configuring SAP Systems via Profile Parameters](https://learning.sap.com/courses/technical-implementation-and-operation-i-of-sap-s-4hana-and-sap-business-suite/configuring-sap-systems-via-profile-parameters)
- [SAPControl Web Service interface — ParameterValue](https://assets.cdn.sap.com/sapcom/docs/2016/09/0a40e60d-8b7c-0010-82c7-eda71af511fa.pdf)

WIP: commands depend on the installed SAP kernel and profile configuration. Not executed or tested against an SAP system.
