# Changelog — SAP Profile Parameters

Only changes to this script are listed. Historical source snapshots were imported into this repository as independent version commits. Each version links to its commit in this repository.

| Version | Changes | Commit |
| --- | --- | --- |
| 1.0 | Initial read-only profile parameter reader. | [v1.0](https://github.com/lukas-woska/sap-profile-parameters/commit/7117ff2cdfe534c8659f57948d4a5042de2cbd89) |
| 1.1 | Added readable comments, help and examples. | [v1.1](https://github.com/lukas-woska/sap-profile-parameters/commit/a98f6de7c43b0e12a37ed81b0da29750e52830d0) |
| 1.2 | Moved to WIP; version and documentation updated. No functional change. | [v1.2](https://github.com/lukas-woska/sap-profile-parameters/commit/611ab45aaa7a93c5906fc341d0733f366b9773da) |
| 1.3 | Added local SAPControl and sappfpar modes, single/all parameter queries, interactive SID/instance/profile confirmation and Linux command examples. Existing file mode preserved. | [v1.3](https://github.com/lukas-woska/sap-profile-parameters/commit/59bee8d402a0da15d82195e8db347e609d7eb35e) |
| 1.4 | Added interactive menu, local instance discovery from sapstartsrv, sapservices and local directories, automatic profile candidates with deduplication and selection, DEFAULT.PFL option and --list mode. Retained explicit CLI modes. | [v1.4](https://github.com/lukas-woska/sap-profile-parameters/commit/640a0ec9404eadf1ebfbebd5068d2a9695d18aa0) |
| 1.5 | Added guided sappfpar profile validation, four-source single-parameter comparison and case-insensitive parameter-name search. Retained automatic instance/profile discovery, local-only operation and read-only behavior. | [v1.5](https://github.com/lukas-woska/sap-profile-parameters/commit/6c9dd57c2ad7c6546c90934c1f54111d40fb5c79) |
| 1.6 | Made the script executable in Git, opened the action menu before instance discovery by default, added --menu, and expanded the main workflow and CLI dispatch for readability. | [v1.6](https://github.com/lukas-woska/sap-profile-parameters/commit/c4563ae5dd80803b26b92006815a7d949761fa08) |
| 1.7 | Promoted to FIN after 26 local checks passed (including mock SAP native commands). Updated validation notes and version label; no change to operational logic. Real SAP integration has not been tested. Added terminal-style workflow diagram, 14-second simulated terminal GIF, testing notes, design decisions, 29 reproducible local checks and automated validation. Quoted a literal mode assignment after ShellCheck review; no change to script logic. | [v1.7](https://github.com/lukas-woska/sap-profile-parameters/commit/718f6de12c2da05b37213f609f66b1a7fa0f3086) |
