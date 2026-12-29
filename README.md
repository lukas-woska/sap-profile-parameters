# SAP Profile Parameters

Read SAP parameters from Linux: profile files, SAP Start Service (SAPControl), or the SAP kernel tool sappfpar. Read-only.

**Version:** 1.3 · **Status:** WIP (not tested on an SAP system)

## Files

- [show-parameters.sh](show-parameters.sh) — Bash script with comments and built-in help.
- [USAGE.md](USAGE.md) — prerequisites, examples and command explanations.
- [CHANGELOG.md](CHANGELOG.md) — changes for each version.

## Quick reference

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
```

SAP modes require the correct SID administrator and interactive target confirmation. SAPControl and sappfpar do not guarantee live ABAP runtime values; use RZ11 for these.

Do not publish real profiles or their output. This is work in progress; review and validate on a non-production system before operational use.

Part of the [SAP Basis Scripts catalogue](https://github.com/lukas-woska/sap-basis-scripts).
