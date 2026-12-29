# SAP Profile Parameters

Read SAP parameters from Linux: profile files, SAP Start Service (SAPControl), or the SAP kernel tool sappfpar. Read-only.

**Version:** 1.7 · **Status:** FIN (local validation passed; SAP integration not tested)

## Files

- [show-parameters.sh](show-parameters.sh) — Bash script with comments and built-in help.
- [USAGE.md](USAGE.md) — prerequisites, examples and command explanations.
- [TESTING.md](TESTING.md) — local test results and SAP integration checklist.
- [CHANGELOG.md](CHANGELOG.md) — changes for each version.

## Quick start

```bash
./show-parameters.sh
```

The script is executable in Git. If your copy has lost the executable permission, restore it using `chmod +x show-parameters.sh`, or run `bash show-parameters.sh` instead. Both open the same menu.

The interactive action menu opens first. After selecting a function, the script discovers local SAP instances, suggests the actual profile path when available, and lets you select the target and parameter. No need to type SID, instance number or a full path if they are detected.

## Menu actions

| Action | Description |
| --- | --- |
| 1. SAPControl | Read parameters known to SAP Start Service. |
| 2. sappfpar | Evaluate the instance profile. |
| 3. File | Read explicit assignments from a profile. |
| 4. Profile check | Kernel validation and memory estimates via `sappfpar check`. |
| 5. Compare | Show one parameter from four sources, with individual labels. |
| 6. Search | Find parameter names by a literal substring in a profile. |

## Workflow

![SAP Profile Parameters workflow](assets/sap-profile-parameters-roadmap.png)

[Watch the 44-second terminal demo (MP4)](assets/sap-profile-parameters-demo.mp4)

The demo uses the v1.7 script with a local test fixture and mocked SAPControl/sappfpar outputs. It illustrates the menu, automatic discovery, parameter comparison and profile validation; it is not a recording of a live SAP system.

## Help

```bash
./show-parameters.sh --help
```

All available options are explained in the built-in help. See [USAGE.md](USAGE.md) for detailed operating instructions.

SAP modes require the correct SID administrator and interactive target confirmation. SAPControl and sappfpar do not guarantee live ABAP runtime values; use RZ11 for these.

Do not publish real profiles or their output. Local Linux validation passed 26 checks, including simulated SAPControl and sappfpar calls. Review and validate on a non-production SAP system before operational use.

Part of the [SAP Basis Scripts catalogue](https://github.com/lukas-woska/sap-basis-scripts).
