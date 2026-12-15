# SecOps Terraform modules

Reusable Terraform modules that wrap low-level Chronicle provider resources and expose consistent interfaces for composition.

## Available modules

| Module | Description |
| --- | --- |
| [`secops-data-rbac`](./secops-data-rbac/) | Manages Data RBAC access labels and scopes |
| [`secops-data-tables`](./secops-data-tables/) | Manages custom Data Tables and CSV row factories |
| [`secops-feeds`](./secops-feeds/) | Manages Chronicle ingestion feeds with Secret Manager integration |
| [`secops-rules`](./secops-rules/) | Manages YARA-L rules, rule deployments, schedules, and reference lists |

## Usage guidelines

- **Pin module versions**: Breaking changes are released under major versions. Pin module source references to a specific tag or commit so you can upgrade or roll back safely.
- **Keep module versions aligned**: When reusing examples from this repository, use the same version across all referenced modules.
- **Fork for strict governance**: If your organization restricts third-party module sources, fork this repository to maintain internal modules and sync upstream updates on your own schedule.
