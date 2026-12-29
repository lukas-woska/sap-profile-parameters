# SAP Profile Parameters

A practical SAP Basis utility for Linux administrators. Discover local SAP instances and inspect, validate or compare profile parameters without manually locating profiles or changing SAP configuration.

Designed for day-to-day Basis troubleshooting when RZ11 is unavailable, or when comparing file settings with SAP Start Service and kernel values.

**Version:** 1.7 · **Status:** FIN (local validation passed; SAP integration not tested)

## Files

- [show-parameters.sh](show-parameters.sh) — Bash script with comments and built-in help.
- [USAGE.md](USAGE.md) — prerequisites, examples and command explanations.
- [DESIGN.md](DESIGN.md) — requirements, decisions and AI-assisted development approach.
- [TESTING.md](TESTING.md) — local test results and SAP integration checklist.
- [CHANGELOG.md](CHANGELOG.md) — changes for each version.
- [LICENSE](LICENSE) — MIT license.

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

## Quick demo

![Terminal demo - guided parameter comparison](assets/sap-profile-parameters-demo.gif)

14-second loop using the v1.7 script with simulated SAP data. No live SAP system was contacted.

## Help

```bash
./show-parameters.sh --help
```

All available options are explained in the built-in help. See [USAGE.md](USAGE.md) for detailed operating instructions.

SAP modes require the correct SID administrator and interactive target confirmation. SAPControl and sappfpar do not guarantee live ABAP runtime values; use RZ11 for these.

Do not publish real profiles or their output. The reproducible Linux regression suite passed 29 checks, including simulated SAPControl and sappfpar calls. [Automated validation](https://github.com/lukas-woska/sap-profile-parameters/actions) runs on pushes and pull requests. Review and validate on a non-production SAP system before operational use.

Part of [Lukáš Woska's SAP Basis automation portfolio](https://github.com/lukas-woska).
