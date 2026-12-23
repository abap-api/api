# ABAP API

One abapGit repository for technical utilities and business objects. The installation branch selects the ABAP platform. Applications will choose embedded, remote or mock access at runtime.

**Status** — Package structure and distribution pipeline only. No business operations or technical implementations are included yet.

## Installation branches

| Branch | Target | Platform packages |
| --- | --- | --- |
| [standard](https://github.com/abap-api/api/tree/standard) | Standard ABAP, targeting 7.02 and later | Standard implementations |
| [cloud](https://github.com/abap-api/api/tree/cloud) | ABAP Cloud | Cloud implementations |

In abapGit, select the branch for your system and a short root package name such as ZAPI. Both distributions include the shared packages. Install only one variant per namespace.

## Development

Make changes on [main](https://github.com/abap-api/api/tree/main). It contains both platform variants, which may define the same ABAP object names. Use the generated branches for installation.

| Source under src/ | Purpose |
| --- | --- |
| technical/{common,standard,cloud} | Technical utilities and platform adapters |
| business | Business interfaces, types and factory |
| embedded/{standard,cloud} | Local SAP implementations |
| remote | Remote clients |
| server/{common,standard,cloud} | Shared dispatcher and platform HTTP handlers |
| mock | Test data and mock implementations |

Pull requests validate both distributions. A push to main publishes changed trees to both installation branches in one atomic push. Each branch has its own history. Generated commits identify the source commit on main. Direct edits to installation branches will be replaced on the next build.

Run `bash generator/build.sh standard` or `bash generator/build.sh cloud` from the repository root to build a Git tree from HEAD without changing your checkout. Inspect the result with `git ls-tree -r <tree-id>`. The checks cover package layout and XML. ABAP syntax and runtime verification are pending.
