# SAP Profile Parameters

Read SAP parameters from Linux: profile files, SAP Start Service (SAPControl), or the SAP kernel tool sappfpar. Read-only.

**Version:** 1.6 · **Status:** WIP (not tested on an SAP system)

## Files

- [show-parameters.sh](show-parameters.sh) — Bash script with comments and built-in help.
- [USAGE.md](USAGE.md) — prerequisites, examples and command explanations.
- [CHANGELOG.md](CHANGELOG.md) — changes for each version.

## Quick start

```bash
./show-parameters.sh
```

The script is executable in Git. If your copy has lost the executable permission, restore it using `chmod +x show-parameters.sh`, or run `bash show-parameters.sh` instead. Both open the same menu.

The interactive action menu opens first. After selecting a function, the script discovers local SAP instances, suggests the actual profile path when available, and lets you select the target and parameter. No need to type SID, instance number or a full path if they are detected.

```bash
bash show-parameters.sh --list
```

List detected candidates without contacting SAP. The results are not a health check.

## Menu actions

| Action | Description |
| --- | --- |
| 1. SAPControl | Read parameters known to SAP Start Service. |
| 2. sappfpar | Evaluate the instance profile. |
| 3. File | Read explicit assignments from a profile. |
| 4. Profile check | Kernel validation and memory estimates via `sappfpar check`. |
| 5. Compare | Show one parameter from four sources, with individual labels. |
| 6. Search | Find parameter names by a literal substring in a profile. |

## Other commands

```bash
bash show-parameters.sh --help
bash show-parameters.sh -h
bash show-parameters.sh '/?'
# Read a profile (read-only)
bash show-parameters.sh /path/to/DEFAULT.PFL
# Query SAP Start Service (prompts for target)
bash show-parameters.sh --sapcontrol DEV 00 rdisp/wp_no_dia
# Evaluate an instance profile with the kernel tool
bash show-parameters.sh --sappfpar
# Check the detected instance profile
bash show-parameters.sh --check
# Compare a parameter or search a profile
bash show-parameters.sh --compare
bash show-parameters.sh --search
```

SAP modes require the correct SID administrator and interactive target confirmation. SAPControl and sappfpar do not guarantee live ABAP runtime values; use RZ11 for these.

Do not publish real profiles or their output. This is work in progress; review and validate on a non-production system before operational use.

Part of the [SAP Basis Scripts catalogue](https://github.com/lukas-woska/sap-basis-scripts).
