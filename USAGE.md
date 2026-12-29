# Display SAP profile parameters

[View script](show-parameters.sh) · [Back to README](README.md)

**Version:** 1.2 · **Status:** WIP

## Purpose

Read explicitly configured parameter assignments from a SAP instance profile or DEFAULT.PFL. This does not change the file or contact the running SAP system.

## Usage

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

## Return codes

| Code | Meaning |
| --- | --- |
| 0 | Completed successfully |
| 1 | Profile unavailable or unreadable |
| 2 | Invalid arguments |
| 3 | Requested parameter not explicitly defined |
 
Other nonzero errors from AWK are passed through.

## Limitations and good practice

This is a simple text reader: it does not calculate effective values, resolve includes, profile variable substitutions or defaults. For active ABAP runtime values use RZ11; use RZ10 to review maintained profiles. Do not commit real profiles or publish their output, since it can disclose confidential settings.
