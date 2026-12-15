# SecOps Terraform modules

Reusable Terraform modules that wrap low-level Chronicle provider resources and expose consistent interfaces for composition.

## Available modules

| Module | Description | Diagram |
| --- | --- | :---: |
| **[`secops-data-rbac`](./secops-data-rbac/)** | Manages Data RBAC access labels and scopes | [<img src="./secops-data-rbac/images/diagram.png" alt="SecOps Data RBAC module diagram" width="260">](./secops-data-rbac/) |
| **[`secops-data-tables`](./secops-data-tables/)** | Manages custom Data Tables and CSV row factories | [<img src="./secops-data-tables/images/diagram.png" alt="SecOps Data Tables module diagram" width="260">](./secops-data-tables/) |
| **[`secops-feeds`](./secops-feeds/)** | Manages Chronicle ingestion feeds with Secret Manager integration | [<img src="./secops-feeds/images/diagram.png" alt="SecOps Feeds module diagram" width="260">](./secops-feeds/) |
| **[`secops-rules`](./secops-rules/)** | Manages YARA-L rules, rule deployments, schedules, and reference lists | [<img src="./secops-rules/images/diagram.png" alt="SecOps Rules module diagram" width="260">](./secops-rules/) |

## Usage guidelines

- **Pin module versions**: Breaking changes are released under major versions. Pin module source references to a specific tag or commit so you can upgrade or roll back safely.
- **Keep module versions aligned**: When reusing examples from this repository, use the same version across all referenced modules.
- **Fork for strict governance**: If your organization restricts third-party module sources, fork this repository to maintain internal modules and sync upstream updates on your own schedule.
