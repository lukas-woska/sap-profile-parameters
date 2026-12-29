#!/usr/bin/env python3
"""Local regression checks for the SAP Basis utility.

No SAP software is needed. The test data is fictional, local directories
are temporary, and SAPControl/sappfpar are replaced by strict mock commands.
"""
import os
from pathlib import Path
import subprocess
import tempfile

import pexpect


SOURCE = Path(__file__).resolve().parents[1] / "show-parameters.sh"


def write_executable(path, content):
    path.write_text(content, encoding="utf-8")
    path.chmod(0o755)


def build_fixture(root):
    """Create a small SAP-like layout and the three mock commands."""
    sap = root / "usr" / "sap"
    shared = root / "sapmnt"
    proc = root / "proc"
    profiles = sap / "DEV" / "SYS" / "profile"
    profiles.mkdir(parents=True)
    profile = profiles / "DEV_D00_example"
    profile.write_text(
        "# Test profile, not real SAP data\n\n"
        "rdisp/wp_no_dia = 12\nrdisp/wp_no_btc = 3\n"
        "abap/heap_area_total = 123456\nignored line\n",
        encoding="utf-8",
    )
    (profiles / "DEFAULT.PFL").write_text("rdisp/wp_no_dia = 8\n")
    ascs = profiles / "DEV_ASCS01_example"
    ascs.write_text("SAPSYSTEMNAME = DEV\n")
    for role in ("D00", "ASCS01", "D02", "HDB03"):
        (sap / "DEV" / role).mkdir()
    (shared / "DEV").mkdir(parents=True)
    (shared / "DEV" / "profile").symlink_to(profiles, target_is_directory=True)
    (sap / "sapservices").write_text(
        f"/usr/sap/DEV/ASCS01/exe/sapstartsrv pf={ascs} -D -u devadm\n"
    )
    (proc / "100").mkdir(parents=True)
    (proc / "100" / "comm").write_text("sapstartsrv\n")
    (proc / "100" / "cmdline").write_bytes(
        b"sapstartsrv\x00pf=" + str(profile).encode() + b"\x00-D\x00"
    )

    bin_dir = root / "mock-bin"
    bin_dir.mkdir()
    write_executable(bin_dir / "id", """#!/usr/bin/env bash
if [[ "$1" == "-un" ]]; then
    echo "${MOCK_OS_USER:-devadm}"
else
    exit 9
fi
""")
    # Reject unexpected methods/arguments instead of returning generic success.
    write_executable(bin_dir / "sapcontrol", """#!/usr/bin/env bash
[[ "$1" == "-nr" && "$2" == "00" && "$3" == "-function" && "$4" == "ParameterValue" ]] || exit 9
[[ "${MOCK_SAP_FAIL:-0}" == 0 ]] || exit 7
case "$5" in
    SAPSYSTEMNAME) printf 'OK\\n%s\\n' "${MOCK_SID:-DEV}" ;;
    rdisp/wp_no_dia) printf 'OK\\n12\\n' ;;
    "") printf 'OK\\nrdisp/wp_no_dia = 12\\n' ;;
    *) exit 8 ;;
esac
""")
    write_executable(bin_dir / "sappfpar", """#!/usr/bin/env bash
[[ "$2" == pf=* && -r "${2#pf=}" && "$3" == nr=00 && "$4" == name=DEV ]] || exit 9
case "$1" in
    check) echo 'MOCK profile validation: 0 warnings, 0 errors'; exit "${MOCK_CHECK_RC:-0}" ;;
    all) echo 'rdisp/wp_no_dia = 12' ;;
    rdisp/wp_no_dia) echo '12' ;;
    *) exit 8 ;;
esac
""")

    # Keep one exact copy for syntax, CLI, and explicit target tests.
    # A second copy redirects only the fixed filesystem roots for discovery,
    # including /proc. This avoids reading or modifying a real SAP layout.
    original = root / "show-parameters.sh"
    source = SOURCE.read_text(encoding="utf-8")
    write_executable(original, source)
    isolated = root / "discovery.sh"
    write_executable(
        isolated,
        source.replace("/usr/sap", str(sap))
        .replace("/sapmnt", str(shared))
        .replace("/proc/", str(proc) + "/"),
    )

    # Only mock SAP tools are available first on PATH. Remove any inherited
    # mock configuration to keep the default test results deterministic.
    env = {k: v for k, v in os.environ.items() if not k.startswith("MOCK_")}
    env["PATH"] = str(bin_dir) + ":/usr/bin:/bin"
    return original, isolated, profile, env


class Checks:
    """Small test runner with clear names and useful failure messages."""

    def __init__(self, script, env):
        self.script = script
        self.env = env
        self.passed = 0

    def verify(self, name, actual_code, output, expected_code=0,
               contains=(), absent=()):
        missing = [item for item in contains if item not in output]
        unexpected = [item for item in absent if item in output]
        if actual_code != expected_code or missing or unexpected:
            raise AssertionError(
                f"{name}: expected exit {expected_code}, got {actual_code}; "
                f"missing={missing}, unexpected={unexpected}\n{output}"
            )
        self.passed += 1
        print(f"PASS {name}", flush=True)

    def cli(self, name, args, expected_code=0, contains=(), absent=(),
            binary=None):
        result = subprocess.run(
            [str(binary or self.script), *map(str, args)],
            env=self.env, text=True, capture_output=True, timeout=10,
        )
        self.verify(name, result.returncode, result.stdout + result.stderr,
                    expected_code, contains, absent)

    def interactive(self, name, args, steps, expected_code=0,
                    contains=(), absent=(), binary=None, extra_env=None):
        """Use a pseudo-terminal because the script requires interactive input."""
        child = pexpect.spawn(
            str(binary or self.script), list(map(str, args)),
            env=self.env | (extra_env or {}), encoding="utf-8",
            timeout=10, dimensions=(40, 160),
        )
        output = ""
        try:
            for prompt, answer in steps:
                child.expect_exact(prompt)
                output += child.before + child.after
                child.sendline(str(answer))
            child.expect(pexpect.EOF)
            output += child.before
            child.close()
        finally:
            if child.isalive():
                child.close(force=True)
        self.verify(name, child.exitstatus, output, expected_code,
                    contains, absent)


def run_checks(root):
    original, isolated, profile, env = build_fixture(root)
    checks = Checks(original, env)
    file_before = profile.read_bytes()
    default_before = profile.with_name("DEFAULT.PFL").read_bytes()
    target = [("SAP SID [DEV]: ", ""), ("Instance number [00]: ", "")]
    path_prompt = [(f"Full instance profile path [{profile}]: ", ""),
                   ("Profile confirmed? [y/N]: ", "y")]
    parameter_prompt = [("Parameter (empty = all) [rdisp/wp_no_dia]: ", "")]
    empty_prompt = [("Parameter (empty = all) []: ", "")]
    discover = [("Select instance []: ", "1"), ("Select profile [1]: ", "1")]
    compare_prompt = [("Exact parameter name [rdisp/wp_no_dia]: ", "")]

    # Basic syntax, help and input validation.
    syntax = subprocess.run(["bash", "-n", str(original)], capture_output=True)
    checks.verify("Bash syntax", syntax.returncode, syntax.stderr.decode())
    for option in ("--help", "-h", "/?"):
        checks.cli(f"Help {option}", [option], contains=("--check", "--compare", "--search"))
    checks.cli("Invalid option", ["--invalid"], 2, ("Unknown option",))
    checks.cli("File all", [profile], contains=("rdisp/wp_no_dia = 12", "abap/heap_area_total"),
               absent=("# Test profile", "ignored line"))
    checks.cli("File exact", ["--file", profile, "rdisp/wp_no_dia"],
               contains=("rdisp/wp_no_dia = 12",), absent=("rdisp/wp_no_btc",))
    checks.cli("Missing parameter", [profile, "foo/bar"], 3, ("not explicitly defined",))
    checks.cli("Invalid parameter", [profile, ";touch"], 2, ("Invalid SAP parameter name",))
    checks.cli("Missing profile", [root / "missing"], 1, ("not readable",))
    checks.cli("No TTY", [], 1, ("interactive terminal",))

    # Menu and discovery; no real /proc, /sapmnt or /usr/sap is examined.
    checks.interactive("Default menu / quit", [], [("Select action [1]: ", "q")],
                       contains=("SAP Profile Parameters", "Profile check"),
                       absent=("Local SAP instance candidates",))
    checks.interactive("Explicit menu / quit", ["--menu"], [("Select action [1]: ", "q")],
                       contains=("SAP Profile Parameters",))
    checks.cli("Discovery list", ["--list"], binary=isolated,
               contains=("D00", "ASCS01", "D02", "running sapstartsrv",
                         "registered in sapservices", "local directory"),
               absent=("HDB03",))
    checks.interactive("File menu discovery", [],
                       [("Select action [1]: ", "3")] + discover
                       + [("Parameter (empty = all) []: ", "rdisp/wp_no_dia")],
                       binary=isolated, contains=("rdisp/wp_no_dia = 12",))

    # Native calls use mock binaries only; wrong target and failure paths matter.
    checks.interactive("SAPControl single", ["--sapcontrol", "DEV", "00", "rdisp/wp_no_dia"],
                       target + parameter_prompt, contains=("Source: SAP Start Service", "12"))
    checks.interactive("SAPControl all", ["--sapcontrol", "DEV", "00"],
                       target + empty_prompt, contains=("rdisp/wp_no_dia = 12",))
    checks.interactive("Reject wrong SID", ["--sapcontrol", "DEV", "00"],
                       target + empty_prompt, 1, ("SID not confirmed",),
                       extra_env={"MOCK_SID": "PRD"})
    checks.interactive("Reject wrong OS user", ["--sapcontrol", "DEV", "00"],
                       target, 1, ("Log in as devadm",),
                       extra_env={"MOCK_OS_USER": "other"})
    checks.interactive("sappfpar single", ["--sappfpar", "DEV", "00", profile, "rdisp/wp_no_dia"],
                       target + path_prompt + parameter_prompt,
                       contains=("Source: sappfpar", "12"))
    checks.interactive("sappfpar all", ["--sappfpar", "DEV", "00", profile],
                       target + path_prompt + empty_prompt,
                       contains=("rdisp/wp_no_dia = 12",))
    checks.interactive("Check via menu", [], [("Select action [1]: ", "4")] + discover,
                       binary=isolated, contains=("MOCK profile validation", "return code: 0"))
    checks.interactive("Check return code", ["--check", "DEV", "00", profile],
                       target + path_prompt, 5, ("return code: 5",),
                       extra_env={"MOCK_CHECK_RC": "5"})
    checks.interactive("Cancel profile confirmation", ["--check", "DEV", "00", profile],
                       target + [(f"Full instance profile path [{profile}]: ", ""),
                                 ("Profile confirmed? [y/N]: ", "n")],
                       1, ("Cancelled",), absent=("MOCK profile validation",))

    # Compare and search: compare all four sources and continue after a failure.
    compare_args = ["--compare", "DEV", "00", profile, "rdisp/wp_no_dia"]
    checks.interactive("Four-source comparison", compare_args,
                       target + path_prompt + compare_prompt,
                       contains=("DEFAULT.PFL (explicit assignment)", "rdisp/wp_no_dia = 8",
                                 "rdisp/wp_no_dia = 12", "sappfpar (evaluated profile)",
                                 "SAPControl (SAP Start Service)"))
    checks.interactive("Comparison continues after SAP failure", compare_args,
                       target + path_prompt + compare_prompt, 1,
                       ("rdisp/wp_no_dia = 8", "SAPControl query unavailable", "1 source(s) unavailable"),
                       extra_env={"MOCK_SAP_FAIL": "1"})
    checks.interactive("Case-insensitive search", ["--search"],
                       discover + [("Parameter name contains (e.g. rdisp/): ", "RDISP/")],
                       binary=isolated, contains=("rdisp/wp_no_dia = 12", "rdisp/wp_no_btc = 3"),
                       absent=("abap/heap_area_total",))
    checks.interactive("Search no match", ["--search"],
                       discover + [("Parameter name contains (e.g. rdisp/): ", "foobar")],
                       3, ("No matching parameter names",), binary=isolated)

    # Read-only contract: compare fixture profiles byte by byte at the end.
    changed = (profile.read_bytes() != file_before
               or profile.with_name("DEFAULT.PFL").read_bytes() != default_before)
    checks.verify("Profiles unchanged", int(changed), "")
    print(f"\n{checks.passed} checks passed")


if __name__ == "__main__":
    # TemporaryDirectory cleans up even if a test fails.
    with tempfile.TemporaryDirectory(prefix="sap-profile-tests-") as directory:
        run_checks(Path(directory))
