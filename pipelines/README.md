# SecOps pipelines

Sample GitOps repositories for managing Google Security Operations (Google SecOps) content through CI/CD pipelines.

| Pipeline | Scope | Stack and CI/CD |
| --- | --- | --- |
| [`dashboards-as-code`](./dashboards-as-code/) | SecOps Native Dashboards | Python, GitHub Actions |
| [`detection-as-code`](./detection-as-code/) | YARA-L rules, rule tags, reference lists, and data tables | Terraform and Python, GitHub Actions and GitLab CI |
| [`detection-as-code-multitenant`](./detection-as-code-multitenant/) | Detection rules and data tables across multiple tenants | Python, GitLab CI |
| [`parsers-as-code`](./parsers-as-code/) | CBN parsers and parser extensions with remote validation | Python, GitHub Actions |
| [`response-as-code`](./response-as-code/) | SOAR playbooks through Chronicle REST APIs | Python, GitHub Actions |
