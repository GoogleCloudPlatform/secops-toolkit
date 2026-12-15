<p align="center" width="100%">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./assets/logo-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="./assets/logo-light.png">
    <img src="./assets/logo-light.png" alt="SecOps Toolkit" style="align-content: center; width: 33%; max-width: 928px">
  </picture>
</p>

# SecOps Toolkit

Automate the deployment, configuration, and day-2 operations of Google Security Operations (Google SecOps) on Google Cloud by using Terraform, CI/CD pipelines, SOAR integrations, and developer tooling.

## Repository overview

| Section | Directory | Purpose |
| --- | --- | --- |
| **Foundation** | [`foundation/`](./foundation/) | Production-ready Google SecOps landing zone across two Terraform stages |
| **Blueprints** | [`blueprints/`](./blueprints/) | Standalone Terraform deployments for monitoring, log collection, tenant setup, and data pipelines |
| **Modules** | [`modules/`](./modules/) | Composable Terraform modules for Chronicle resources |
| **Pipelines** | [`pipelines/`](./pipelines/) | Sample GitOps CI/CD repositories for detections, parsers, dashboards, and SOAR playbooks |
| **Integrations** | [`integrations/`](./integrations/) | Custom Google SecOps SOAR integration with administrative actions and jobs |
| **Extensions** | [`extensions/`](./extensions/) | Editor extensions for authoring Google SecOps configurations |

## Foundation

End-to-end reference implementation for deploying a production-ready Google SecOps environment in a new or existing Google Cloud organization. See [`foundation/`](./foundation/) for the full three-step lifecycle (Stage 0, manual tenant provisioning, and Stage 1).

| Stage | Scope |
| --- | --- |
| [`0-project`](./foundation/0-project/) | Folder and project setup, Chronicle API, onboarding IAM, optional CMEK, and optional VPC Service Controls |
| [`1-secops`](./foundation/1-secops/) | Custom roles, additive IAM, Data RBAC, SOAR taxonomy, feeds, Secret Manager storage, and Cloud Monitoring |

## Blueprints

Standalone deployments and tools for operationalizing Google SecOps. See [`blueprints/`](./blueprints/).

| Blueprint | Category | Description |
| --- | --- | --- |
| [`secops-monitoring`](./blueprints/secops-monitoring/) | Observability | Cloud Monitoring dashboard and 10 alert policies for ingestion, forwarders, and Chronicle API health |
| [`secops-tenant`](./blueprints/secops-tenant/) | Tenant setup | Single-tenant provisioning, folder-scoped GCP log ingestion, rules, reference lists, and Data RBAC |
| [`secops-tenant-factory`](./blueprints/secops-tenant-factory/) | Tenant setup | YAML-driven multi-tenant factory built on the `secops-tenant` blueprint |
| [`bindplane-gce`](./blueprints/bindplane-gce/) | Log collection | Containerized BindPlane OP configuration for Container-Optimized OS on Compute Engine |
| [`bindplane-gke`](./blueprints/bindplane-gke/) | Log collection | Scalable BindPlane OP management console on GKE with Cloud SQL and Pub/Sub |
| [`secops-gke-forwarder`](./blueprints/secops-gke-forwarder/) | Log collection | Multi-tenant Google SecOps forwarder deployment on GKE |
| [`secops-archiver`](./blueprints/secops-archiver/) | Data pipelines | Automated raw log export from Google SecOps to Cloud Storage for long-term retention |
| [`secops-anonymization-pipeline`](./blueprints/secops-anonymization-pipeline/) | Data pipelines | Raw log export, optional anonymization, and re-import into another Google SecOps tenant |
| [`secops-ai-migration-helper`](./blueprints/secops-ai-migration-helper/) | Migration | Prototype GenAI workflow for migrating SIEM detection rules to YARA-L |

## Modules

Reusable Terraform modules that wrap low-level Chronicle provider resources. See [`modules/`](./modules/).

| Module | Description |
| --- | --- |
| [`secops-data-rbac`](./modules/secops-data-rbac/) | Manages Data RBAC access labels and scopes |
| [`secops-data-tables`](./modules/secops-data-tables/) | Manages custom Data Tables and CSV row factories |
| [`secops-feeds`](./modules/secops-feeds/) | Manages Chronicle ingestion feeds with Secret Manager integration |
| [`secops-rules`](./modules/secops-rules/) | Manages YARA-L rules, rule deployments, schedules, and reference lists |

## Pipelines

Sample GitOps repositories for managing Google SecOps content through CI/CD. See [`pipelines/`](./pipelines/).

| Pipeline | Scope | Stack and CI/CD |
| --- | --- | --- |
| [`dashboards-as-code`](./pipelines/dashboards-as-code/) | SecOps Native Dashboards | Python, GitHub Actions |
| [`detection-as-code`](./pipelines/detection-as-code/) | YARA-L rules, rule tags, reference lists, and data tables | Terraform and Python, GitHub Actions and GitLab CI |
| [`detection-as-code-multitenant`](./pipelines/detection-as-code-multitenant/) | Detection rules and data tables across multiple tenants | Python, GitLab CI |
| [`parsers-as-code`](./pipelines/parsers-as-code/) | CBN parsers and parser extensions with remote validation | Python, GitHub Actions |
| [`response-as-code`](./pipelines/response-as-code/) | SOAR playbooks through Chronicle REST APIs | Python, GitHub Actions |

## Integrations

Custom Google SecOps SOAR integrations and upload utilities. See [`integrations/`](./integrations/).

| Integration | Description |
| --- | --- |
| [`SecOpsToolkit`](./integrations/) | Custom SOAR integration providing the `Ping` action and the `ScheduledQueryJob`, `RulesMonitoring`, and `BindplaneAgentsExportSync` jobs |

## Extensions

Editor extensions for authoring Google SecOps configurations. See [`extensions/`](./extensions/).

| Extension | Description |
| --- | --- |
| [`secops-grok-language`](./extensions/secops-grok-language/) | Visual Studio Code extension for Google SecOps Grok parser syntax highlighting and formatting |

## Contributing and license

See [CONTRIBUTING.md](./CONTRIBUTING.md) for local validation and pull request guidelines. This repository is licensed under the [Apache License 2.0](./LICENSE).
