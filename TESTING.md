# Testing notes — SAP Profile Parameters v1.7

**Release status:** FIN (local validation passed)  
**Live SAP integration:** Not tested

## Local validation

26 of 26 checks passed before the FIN release. The reproducible suite now contains 29 checks, all passed locally. No actual SAP system was contacted.

| Test area | Result |
| --- | --- |
| Bash syntax; help variants; unknown option; no TTY | PASS |
| Read all/exact parameter; missing parameter/profile; invalid name | PASS |
| Default and explicit menu; quit | PASS |
| Discovery list and automatic profile selection | PASS — isolated filesystem fixture |
| SAPControl single/all parameters; mismatched SID; wrong OS user | PASS — mocks |
| sappfpar single value; profile check; nonzero exit status | PASS — mocks |
| Four-source comparison; unavailable SAP Start Service | PASS — mocks |
| Case-insensitive name search; no match | PASS |

## Reproduce the local checks

Run on a Linux host or Linux development environment with Bash and Python 3.9 or later:

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r tests/requirements.txt
python tests/test_local.py
```

The runner uses [pexpect](https://github.com/pexpect/pexpect) to exercise interactive menus. It creates a temporary fixture, redirects the discovery copy's fixed filesystem roots, and puts strict mock commands first on PATH. The explicit-argument tests use an exact source copy. No SAP server, credentials or customer data are required. The fixture is removed automatically, and the final check verifies that both test profiles remain unchanged.

### Automated validation

The [GitHub Actions workflow](.github/workflows/validate.yml) runs on pushes to main, pull requests targeting main, or manual dispatch. The workflow checks Bash syntax, executes the regression suite and runs ShellCheck at warning severity. It uses read-only repository permissions and does not connect to SAP.

Local result: 29/29 checks passed. The [first CI run](https://github.com/lukas-woska/sap-profile-parameters/actions/runs/52613518365) passed all 29 checks, but ShellCheck flagged an unquoted literal assignment (SC2209). The assignment was quoted without changing behavior, and all 29 checks passed again locally. See the [Actions tab](https://github.com/lukas-woska/sap-profile-parameters/actions) for the latest automated result. Live SAP validation remains pending.

## Visual demonstration

[Workflow diagram](assets/sap-profile-parameters-roadmap.png) · [14-second terminal GIF](assets/sap-profile-parameters-demo.gif)

The GIF was produced from captured v1.7 script output and shows guided four-source parameter comparison. The demonstration uses a temporary filesystem with synthetic DEV/D00 and DEV/ASCS01 entries, sample profiles and mock SAPControl and sappfpar binaries. Displayed paths are normalized to standard SAP paths. No genuine customer or production data is included.

Two demonstration flows completed with exit code 0: guided four-source parameter comparison (shown in the GIF) and guided profile check (not shown). The mock check result is illustrative, not evidence that an actual SAP profile is valid.

## Pending live SAP validation

Use an authorized non-production SAP Linux host with a suitable installed kernel, as the correct SID administrator. Do not use production for an initial validation.

- [ ] Record SAP release/kernel, Linux distribution and instance type without customer-identifying data.
- [ ] Confirm discovery against actual local instance directories, sapstartsrv arguments and sapservices registrations.
- [ ] Verify detected instance profile and DEFAULT.PFL against the actual start profile, including virtual host names and symbolic links.
- [ ] Confirm ParameterValue for one known, non-sensitive parameter and all-parameter handling.
- [ ] Compare sappfpar evaluation with the corresponding direct kernel command.
- [ ] Review sappfpar check output, warnings and native return code.
- [ ] Confirm four-source comparison and compare the selected parameter with RZ11 where applicable.
- [ ] Search parameter names; check graceful failure on unavailable SAP Start Service or unreadable profile.
- [ ] Record actual results and any limitations; replace the demonstration with sanitized recording only after authorization.

The script is read-only and does not change configuration or restart SAP instances. FIN reflects local completion, not certification of live SAP integration.
