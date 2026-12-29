# Design notes

## Problem

SAP Basis administrators often need to locate instance profiles, inspect parameters and compare values from several sources while troubleshooting. Manually finding the correct SID, instance and profile adds unnecessary steps.

## Requirements

- Start with a simple interactive menu.
- Discover local SAP instances and suggest the correct profile.
- Support SAPControl, sappfpar, profile-file inspection, validation, comparison and name search.
- Confirm the target and use the correct SID administrator for native SAP commands.
- Keep operations read-only; never restart instances or edit SAP configuration.
- Use understandable Bash, meaningful comments and a built-in help screen.
- Handle invalid input, unavailable tools and ambiguous discovery explicitly.

## Design decisions

| Decision | Reason |
| --- | --- |
| Discover from sapstartsrv, sapservices and local directories | Use local evidence rather than guess a profile path. |
| Confirm ambiguous choices | Shared profile directories may contain other hosts' profiles. |
| Keep parameter sources separate | File settings, kernel evaluation and SAP Start Service values can differ. |
| Use native SAP tools | Preserve familiar SAP Basis troubleshooting methods. |
| Keep the default flow interactive | Reduce command-line memorization while retaining explicit CLI options. |
| Use mocks for local tests | Validate the Bash logic without a SAP installation or customer data. |

## AI-assisted development

The project combines SAP Basis operational knowledge with AI-assisted coding. The requirements were refined through iterative review rather than accepting the first generated implementation. The example below summarizes the design brief; it is not a transcript of private conversations.

> Create a read-only Linux Bash utility for SAP Basis administrators. Discover local SAP instances and profiles automatically, ask the operator to confirm the target, and provide simple access to SAPControl, sappfpar and profile-file checks. Explain each command in readable comments and help. Validate the workflow, error paths and the read-only behavior before considering it complete.

The main iterations were direct profile reading, native SAP parameter sources, automatic discovery, guided comparison and profile validation, then an executable menu and local regression checks. See [CHANGELOG.md](CHANGELOG.md).

## Validation and release approach

1. Define an operational problem and safety constraints.
2. Review the generated Bash for readability and correct SAP assumptions.
3. Check syntax, run mock-based functional tests and inspect failed cases.
4. Review the documentation and limitations alongside the code.
5. Validate against an authorized non-production SAP system when available.

The FIN designation records completion of the local release, not certification of actual SAP integration. See [TESTING.md](TESTING.md) for what has and has not been tested.
