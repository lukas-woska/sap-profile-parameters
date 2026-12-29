# SAP Profile Parameters

Read explicitly configured SAP profile parameters without modifying the profile.

**Version:** 1.2 · **Status:** WIP (not tested on an SAP system)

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
```

Do not publish real profiles or their output. This is work in progress; review and validate on a non-production system before operational use.

Part of the [SAP Basis Scripts catalogue](https://github.com/lukas-woska/sap-basis-scripts).
