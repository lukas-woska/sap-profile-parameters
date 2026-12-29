# Changelog — SAP Profile Parameters

Only changes to this script are listed. Historical source snapshots were imported into this repository as independent version commits. Historical source links point to the original collection; new versions are committed directly here.

| Version | Changes | Source |
| --- | --- | --- |
| 1.0 | Initial read-only profile parameter reader. | [1.0](https://github.com/lukas-woska/sap-basis-scripts/commit/03f05eb6fcbcf0294c0c1112af61d4c67b75b4e2) |
| 1.1 | Added readable comments, help and examples. | [1.1](https://github.com/lukas-woska/sap-basis-scripts/commit/96f1119333d620b8c7f7f9369efb7a56368aab7d) |
| 1.2 | Moved to WIP; version and documentation updated. No functional change. | [1.2](https://github.com/lukas-woska/sap-basis-scripts/commit/f427cfb30ae0d0bf1218694245bc69cc43074c12) |
| 1.3 | Added local SAPControl and sappfpar modes, single/all parameter queries, interactive SID/instance/profile confirmation and Linux command examples. Existing file mode preserved. | This repository |
| 1.4 | Added interactive menu, local instance discovery from sapstartsrv, sapservices and local directories, automatic profile candidates with deduplication and selection, DEFAULT.PFL option and --list mode. Retained explicit CLI modes. | This repository |
| 1.5 | Added guided sappfpar profile validation, four-source single-parameter comparison and case-insensitive parameter-name search. Retained automatic instance/profile discovery, local-only operation and read-only behavior. | This repository |
| 1.6 | Made the script executable in Git, opened the action menu before instance discovery by default, added --menu, and expanded the main workflow and CLI dispatch for readability. | This repository |
| 1.7 | Promoted to FIN after 26 local checks passed (including mock SAP native commands). Updated validation notes and version label; no change to operational logic. Real SAP integration has not been tested. Added terminal-style workflow diagram, 14-second simulated terminal GIF and testing notes (documentation only). | This repository |
