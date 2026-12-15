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

<p align="center">
  <a href="./foundation/">
    <img src="./foundation/stages.png" alt="SecOps Toolkit Foundation lifecycle" width="760">
  </a>
</p>

| Stage | Scope | Diagram |
| --- | --- | :---: |
| **[`0-project`](./foundation/0-project/)** | Folder and project setup, Chronicle API, onboarding IAM, optional CMEK, and optional VPC Service Controls | [<img src="./foundation/0-project/images/hierarchy_diagram.png" alt="Stage 0 GCP hierarchy diagram" width="260">](./foundation/0-project/) |
| **[`1-secops`](./foundation/1-secops/)** | Custom roles, additive IAM, Data RBAC, SOAR taxonomy, feeds, Secret Manager storage, and Cloud Monitoring | [<img src="./foundation/1-secops/images/diagram.png" alt="Stage 1 SecOps architecture diagram" width="260">](./foundation/1-secops/) |

## Blueprints

Standalone deployments and tools for operationalizing Google SecOps. See [`blueprints/`](./blueprints/).

| Blueprint | Description | Diagram |
| --- | --- | :---: |
| **[`secops-monitoring`](./blueprints/secops-monitoring/)**<br>*Observability* | Cloud Monitoring dashboard and 10 alert policies for ingestion, forwarders, and Chronicle API health | [<img src="./blueprints/secops-monitoring/images/data_ingestion.png" alt="SecOps Monitoring dashboard" width="260">](./blueprints/secops-monitoring/) |
| **[`secops-tenant`](./blueprints/secops-tenant/)**<br>*Tenant setup* | Single-tenant provisioning, folder-scoped GCP log ingestion, rules, reference lists, and Data RBAC | [<img src="./blueprints/secops-tenant/images/diagram.png" alt="SecOps Tenant diagram" width="260">](./blueprints/secops-tenant/) |
| **[`secops-tenant-factory`](./blueprints/secops-tenant-factory/)**<br>*Tenant setup* | YAML-driven multi-tenant factory built on the `secops-tenant` blueprint | [<img src="./blueprints/secops-tenant-factory/images/diagram.png" alt="SecOps Tenant Factory diagram" width="260">](./blueprints/secops-tenant-factory/) |
| **[`bindplane-gce`](./blueprints/bindplane-gce/)**<br>*Log collection* | Containerized BindPlane OP configuration for Container-Optimized OS on Compute Engine | [<img src="./blueprints/bindplane-gce/images/diagram.png" alt="BindPlane OP on Compute Engine diagram" width="260">](./blueprints/bindplane-gce/) |
| **[`bindplane-gke`](./blueprints/bindplane-gke/)**<br>*Log collection* | Scalable BindPlane OP management console on GKE with Cloud SQL and Pub/Sub | [<img src="./blueprints/bindplane-gke/images/diagram.png" alt="BindPlane OP on GKE diagram" width="260">](./blueprints/bindplane-gke/) |
| **[`secops-gke-forwarder`](./blueprints/secops-gke-forwarder/)**<br>*Log collection* | Multi-tenant Google SecOps forwarder deployment on GKE | [<img src="./blueprints/secops-gke-forwarder/images/diagram.png" alt="SecOps GKE Forwarder diagram" width="260">](./blueprints/secops-gke-forwarder/) |
| **[`secops-archiver`](./blueprints/secops-archiver/)**<br>*Data pipelines* | Automated raw log export from Google SecOps to Cloud Storage for long-term retention | [<img src="./blueprints/secops-archiver/images/diagram.png" alt="SecOps Archiver diagram" width="260">](./blueprints/secops-archiver/) |
| **[`secops-anonymization-pipeline`](./blueprints/secops-anonymization-pipeline/)**<br>*Data pipelines* | Raw log export, optional anonymization, and re-import into another Google SecOps tenant | [<img src="./blueprints/secops-anonymization-pipeline/images/diagram.png" alt="SecOps Anonymization Pipeline diagram" width="260">](./blueprints/secops-anonymization-pipeline/) |
| **[`secops-ai-migration-helper`](./blueprints/secops-ai-migration-helper/)**<br>*Migration* | Prototype GenAI workflow for migrating SIEM detection rules to YARA-L | [<img src="./blueprints/secops-ai-migration-helper/misc/yaral/images/steps_overview.png" alt="SecOps AI Migration Helper workflow" width="260">](./blueprints/secops-ai-migration-helper/) |

## Modules

Reusable Terraform modules that wrap low-level Chronicle provider resources. See [`modules/`](./modules/).

| Module | Description | Diagram |
| --- | --- | :---: |
| **[`secops-data-rbac`](./modules/secops-data-rbac/)** | Manages Data RBAC access labels and scopes | [<img src="./modules/secops-data-rbac/images/diagram.png" alt="SecOps Data RBAC module diagram" width="260">](./modules/secops-data-rbac/) |
| **[`secops-data-tables`](./modules/secops-data-tables/)** | Manages custom Data Tables and CSV row factories | [<img src="./modules/secops-data-tables/images/diagram.png" alt="SecOps Data Tables module diagram" width="260">](./modules/secops-data-tables/) |
| **[`secops-feeds`](./modules/secops-feeds/)** | Manages Chronicle ingestion feeds with Secret Manager integration | [<img src="./modules/secops-feeds/images/diagram.png" alt="SecOps Feeds module diagram" width="260">](./modules/secops-feeds/) |
| **[`secops-rules`](./modules/secops-rules/)** | Manages YARA-L rules, rule deployments, schedules, and reference lists | [<img src="./modules/secops-rules/images/diagram.png" alt="SecOps Rules module diagram" width="260">](./modules/secops-rules/) |

## Pipelines

Sample GitOps repositories for managing Google SecOps content through CI/CD. See [`pipelines/`](./pipelines/).

| Pipeline | Scope and stack | Diagram |
| --- | --- | :---: |
| **[`dashboards-as-code`](./pipelines/dashboards-as-code/)**<br>*Python, GitHub Actions* | Manages SecOps Native Dashboards as code | [<img src="./pipelines/dashboards-as-code/images/diagram.png" alt="Dashboards as Code pipeline diagram" width="260">](./pipelines/dashboards-as-code/) |
| **[`detection-as-code`](./pipelines/detection-as-code/)**<br>*Terraform and Python, GitHub Actions and GitLab CI* | Manages YARA-L rules, rule tags, reference lists, and data tables | [<img src="./pipelines/detection-as-code/images/diagram.png" alt="Detection as Code pipeline diagram" width="260">](./pipelines/detection-as-code/) |
| **[`detection-as-code-multitenant`](./pipelines/detection-as-code-multitenant/)**<br>*Python, GitLab CI* | Deploys detection rules and data tables across multiple tenants | [<img src="./pipelines/detection-as-code-multitenant/images/diagram.png" alt="Multitenant Detection as Code pipeline diagram" width="260">](./pipelines/detection-as-code-multitenant/) |
| **[`parsers-as-code`](./pipelines/parsers-as-code/)**<br>*Python, GitHub Actions* | Manages CBN parsers and parser extensions with remote validation | [<img src="./pipelines/parsers-as-code/images/diagram.png" alt="Parsers as Code pipeline diagram" width="260">](./pipelines/parsers-as-code/) |
| **[`response-as-code`](./pipelines/response-as-code/)**<br>*Python, GitHub Actions* | Manages SOAR playbooks through Chronicle REST APIs | [<img src="./pipelines/response-as-code/images/diagram.png" alt="Response as Code pipeline diagram" width="260">](./pipelines/response-as-code/) |

## Integrations

Custom Google SecOps SOAR integrations and upload utilities. See [`integrations/`](./integrations/).

| Integration | Description | Preview |
| --- | --- | :---: |
| **[`SecOpsToolkit`](./integrations/)** | Custom SOAR integration providing the `Ping` action and the `ScheduledQueryJob`, `RulesMonitoring`, and `BindplaneAgentsExportSync` jobs | [<img src="./integrations/images/secopstoolkit.png" alt="SecOpsToolkit SOAR integration" width="90">](./integrations/) |

## Extensions

Editor extensions for authoring Google SecOps configurations. See [`extensions/`](./extensions/).

| Extension | Description |
| --- | --- |
| **[`secops-grok-language`](./extensions/secops-grok-language/)** | Visual Studio Code extension for Google SecOps Grok parser syntax highlighting and formatting |

## Contributing and license

See [CONTRIBUTING.md](./CONTRIBUTING.md) for local validation and pull request guidelines. This repository is licensed under the [Apache License 2.0](./LICENSE).
