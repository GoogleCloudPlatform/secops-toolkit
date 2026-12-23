<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="./assets/logo-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="./assets/logo-light.png">
    <img src="./assets/logo-light.png" alt="SecOps Toolkit" width="280">
  </picture>
</p>

<h1 align="center">SecOps Toolkit</h1>

<p align="center">
  Automate the deployment, configuration, and day-2 operations of Google Security Operations (Google SecOps) on Google Cloud by using Terraform, CI/CD pipelines, SOAR integrations, and developer tooling.
</p>

<p align="center">
  <a href="#foundation">Foundation</a> &middot;
  <a href="#blueprints">Blueprints</a> &middot;
  <a href="#modules">Modules</a> &middot;
  <a href="#pipelines">Pipelines</a> &middot;
  <a href="#integrations">Integrations</a> &middot;
  <a href="#extensions">Extensions</a>
</p>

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
    <img src="./foundation/stages.png" alt="SecOps Toolkit Foundation three-step deployment lifecycle" width="100%">
  </a>
</p>

<table>
  <tr>
    <td width="50%" align="center" valign="middle">
      <a href="./foundation/0-project/">
        <img src="./foundation/0-project/images/hierarchy_diagram.png" alt="Stage 0 GCP hierarchy and VPC Service Controls architecture" width="100%">
      </a>
    </td>
    <td width="50%" align="center" valign="middle">
      <a href="./foundation/1-secops/">
        <img src="./foundation/1-secops/images/diagram.png" alt="Stage 1 Google SecOps tenant architecture" width="100%">
      </a>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong><a href="./foundation/0-project/"><code>0-project</code></a></strong> &nbsp;<sub>Stage 0 · Environment preparation</sub>
      <br>
      Folder and project setup, Chronicle API, onboarding IAM, optional CMEK, and optional VPC Service Controls.
    </td>
    <td width="50%" valign="top">
      <strong><a href="./foundation/1-secops/"><code>1-secops</code></a></strong> &nbsp;<sub>Stage 1 · Tenant configuration</sub>
      <br>
      Custom roles, additive IAM, Data RBAC, SOAR taxonomy, feeds, Secret Manager storage, and Cloud Monitoring.
    </td>
  </tr>
</table>

## Blueprints

Standalone deployments and tools for operationalizing Google SecOps. See [`blueprints/`](./blueprints/).

<table>
  <tr>
    <td width="33%" align="center" valign="middle">
      <a href="./blueprints/secops-monitoring/">
        <img src="./blueprints/secops-monitoring/images/data_ingestion.png" alt="SecOps Monitoring dashboard" width="100%">
      </a>
    </td>
    <td width="33%" align="center" valign="middle">
      <a href="./blueprints/secops-tenant/">
        <img src="./blueprints/secops-tenant/images/diagram.png" alt="SecOps Tenant blueprint architecture" width="100%">
      </a>
    </td>
    <td width="33%" align="center" valign="middle">
      <a href="./blueprints/secops-tenant-factory/">
        <img src="./blueprints/secops-tenant-factory/images/diagram.png" alt="SecOps Tenant Factory architecture" width="100%">
      </a>
    </td>
  </tr>
  <tr>
    <td width="33%" valign="top">
      <strong><a href="./blueprints/secops-monitoring/"><code>secops-monitoring</code></a></strong>
      <br>
      <sub>Observability</sub>
      <br>
      Two Cloud Monitoring dashboards plus Tier 1 and Tier 2 alert policies for ingestion, feeds, parsers, agents, CMEK, Chronicle APIs, detection rule guardrails, and audit governance.
    </td>
    <td width="33%" valign="top">
      <strong><a href="./blueprints/secops-tenant/"><code>secops-tenant</code></a></strong>
      <br>
      <sub>Tenant setup</sub>
      <br>
      Single-tenant provisioning, folder-scoped GCP log ingestion, rules, reference lists, and Data RBAC.
    </td>
    <td width="33%" valign="top">
      <strong><a href="./blueprints/secops-tenant-factory/"><code>secops-tenant-factory</code></a></strong>
      <br>
      <sub>Tenant setup</sub>
      <br>
      YAML-driven multi-tenant factory built on the <code>secops-tenant</code> blueprint.
    </td>
  </tr>
  <tr>
    <td width="33%" align="center" valign="middle">
      <a href="./blueprints/bindplane-gce/">
        <img src="./blueprints/bindplane-gce/images/diagram.png" alt="BindPlane on GCE architecture" width="83%">
      </a>
    </td>
    <td width="33%" align="center" valign="middle">
      <a href="./blueprints/bindplane-gke/">
        <img src="./blueprints/bindplane-gke/images/diagram.png" alt="BindPlane on GKE architecture" width="100%">
      </a>
    </td>
    <td width="33%" align="center" valign="middle">
      <a href="./blueprints/secops-gke-forwarder/">
        <img src="./blueprints/secops-gke-forwarder/images/diagram.png" alt="SecOps GKE Forwarder architecture" width="100%">
      </a>
    </td>
  </tr>
  <tr>
    <td width="33%" valign="top">
      <strong><a href="./blueprints/bindplane-gce/"><code>bindplane-gce</code></a></strong>
      <br>
      <sub>Log collection</sub>
      <br>
      Containerized BindPlane OP configuration for Container-Optimized OS on Compute Engine.
    </td>
    <td width="33%" valign="top">
      <strong><a href="./blueprints/bindplane-gke/"><code>bindplane-gke</code></a></strong>
      <br>
      <sub>Log collection</sub>
      <br>
      Scalable BindPlane OP management console on GKE with Cloud SQL and Pub/Sub.
    </td>
    <td width="33%" valign="top">
      <strong><a href="./blueprints/secops-gke-forwarder/"><code>secops-gke-forwarder</code></a></strong>
      <br>
      <sub>Log collection</sub>
      <br>
      Multi-tenant Google SecOps forwarder deployment on GKE.
    </td>
  </tr>
  <tr>
    <td width="33%" align="center" valign="middle">
      <a href="./blueprints/secops-archiver/">
        <img src="./blueprints/secops-archiver/images/diagram.png" alt="SecOps Archiver architecture" width="100%">
      </a>
    </td>
    <td width="33%" align="center" valign="middle">
      <a href="./blueprints/secops-anonymization-pipeline/">
        <img src="./blueprints/secops-anonymization-pipeline/images/diagram.png" alt="SecOps Anonymization Pipeline architecture" width="100%">
      </a>
    </td>
    <td width="33%" align="center" valign="middle">
      <a href="./blueprints/secops-ai-migration-helper/">
        <img src="./blueprints/secops-ai-migration-helper/misc/yaral/images/steps_overview.png" alt="SecOps AI Migration Helper workflow" width="100%">
      </a>
    </td>
  </tr>
  <tr>
    <td width="33%" valign="top">
      <strong><a href="./blueprints/secops-archiver/"><code>secops-archiver</code></a></strong>
      <br>
      <sub>Data pipelines</sub>
      <br>
      Automated raw log export from Google SecOps to Cloud Storage for long-term retention.
    </td>
    <td width="33%" valign="top">
      <strong><a href="./blueprints/secops-anonymization-pipeline/"><code>secops-anonymization-pipeline</code></a></strong>
      <br>
      <sub>Data pipelines</sub>
      <br>
      Raw log export, optional anonymization, and re-import into another Google SecOps tenant.
    </td>
    <td width="33%" valign="top">
      <strong><a href="./blueprints/secops-ai-migration-helper/"><code>secops-ai-migration-helper</code></a></strong>
      <br>
      <sub>Migration</sub>
      <br>
      Prototype GenAI workflow for migrating SIEM detection rules to YARA-L.
    </td>
  </tr>
</table>

## Modules

Reusable Terraform modules that wrap low-level Chronicle provider resources. See [`modules/`](./modules/).

<table>
  <tr>
    <td width="50%" align="center" valign="middle">
      <a href="./modules/secops-data-rbac/">
        <img src="./modules/secops-data-rbac/images/diagram.png" alt="SecOps Data RBAC module diagram" width="100%">
      </a>
    </td>
    <td width="50%" align="center" valign="middle">
      <a href="./modules/secops-data-tables/">
        <img src="./modules/secops-data-tables/images/diagram.png" alt="SecOps Data Tables module diagram" width="100%">
      </a>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong><a href="./modules/secops-data-rbac/"><code>secops-data-rbac</code></a></strong>
      <br>
      Manages Data RBAC access labels and scopes.
    </td>
    <td width="50%" valign="top">
      <strong><a href="./modules/secops-data-tables/"><code>secops-data-tables</code></a></strong>
      <br>
      Manages custom Data Tables and CSV row factories.
    </td>
  </tr>
  <tr>
    <td width="50%" align="center" valign="middle">
      <a href="./modules/secops-feeds/">
        <img src="./modules/secops-feeds/images/diagram.png" alt="SecOps Feeds module diagram" width="100%">
      </a>
    </td>
    <td width="50%" align="center" valign="middle">
      <a href="./modules/secops-rules/">
        <img src="./modules/secops-rules/images/diagram.png" alt="SecOps Rules module diagram" width="100%">
      </a>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong><a href="./modules/secops-feeds/"><code>secops-feeds</code></a></strong>
      <br>
      Manages Chronicle ingestion feeds with Secret Manager integration.
    </td>
    <td width="50%" valign="top">
      <strong><a href="./modules/secops-rules/"><code>secops-rules</code></a></strong>
      <br>
      Manages YARA-L rules, rule deployments, schedules, and reference lists.
    </td>
  </tr>
</table>

## Pipelines

Sample GitOps repositories for managing Google SecOps content through CI/CD. See [`pipelines/`](./pipelines/).

<table>
  <tr>
    <td width="33%" align="center" valign="middle">
      <a href="./pipelines/detection-as-code/">
        <img src="./pipelines/detection-as-code/images/diagram.png" alt="Detection as Code pipeline architecture" width="100%">
      </a>
    </td>
    <td width="33%" align="center" valign="middle">
      <a href="./pipelines/parsers-as-code/">
        <img src="./pipelines/parsers-as-code/images/diagram.png" alt="Parsers as Code pipeline architecture" width="100%">
      </a>
    </td>
    <td width="33%" align="center" valign="middle">
      <a href="./pipelines/response-as-code/">
        <img src="./pipelines/response-as-code/images/diagram.png" alt="Response as Code pipeline architecture" width="100%">
      </a>
    </td>
  </tr>
  <tr>
    <td width="33%" valign="top">
      <strong><a href="./pipelines/detection-as-code/"><code>detection-as-code</code></a></strong>
      <br>
      <sub>Terraform and Python · GitHub Actions, GitLab CI</sub>
      <br>
      YARA-L rules, rule tags, reference lists, and data tables.
    </td>
    <td width="33%" valign="top">
      <strong><a href="./pipelines/parsers-as-code/"><code>parsers-as-code</code></a></strong>
      <br>
      <sub>Python · GitHub Actions</sub>
      <br>
      CBN parsers and parser extensions with remote validation.
    </td>
    <td width="33%" valign="top">
      <strong><a href="./pipelines/response-as-code/"><code>response-as-code</code></a></strong>
      <br>
      <sub>Python · GitHub Actions</sub>
      <br>
      SOAR playbooks managed through Chronicle REST APIs.
    </td>
  </tr>
</table>

<table>
  <tr>
    <td width="50%" align="center" valign="middle">
      <a href="./pipelines/dashboards-as-code/">
        <img src="./pipelines/dashboards-as-code/images/diagram.png" alt="Dashboards as Code pipeline architecture" width="100%">
      </a>
    </td>
    <td width="50%" align="center" valign="middle">
      <a href="./pipelines/detection-as-code-multitenant/">
        <img src="./pipelines/detection-as-code-multitenant/images/diagram.png" alt="Multi-tenant Detection as Code pipeline architecture" width="100%">
      </a>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <strong><a href="./pipelines/dashboards-as-code/"><code>dashboards-as-code</code></a></strong>
      <br>
      <sub>Python · GitHub Actions</sub>
      <br>
      GitOps lifecycle for Google SecOps Native Dashboards across dev and prod tenants.
    </td>
    <td width="50%" valign="top">
      <strong><a href="./pipelines/detection-as-code-multitenant/"><code>detection-as-code-multitenant</code></a></strong>
      <br>
      <sub>Python · GitLab CI</sub>
      <br>
      Detection rules and data tables deployed across multiple Google SecOps tenants.
    </td>
  </tr>
</table>

## Integrations

Custom Google SecOps SOAR integrations and upload utilities. See [`integrations/`](./integrations/).

<table>
  <tr>
    <td width="210" align="center" valign="middle">
      <a href="./integrations/">
        <img src="./integrations/images/secopstoolkit.png" alt="SecOpsToolkit SOAR integration" width="185">
      </a>
    </td>
    <td valign="middle">
      <strong><a href="./integrations/"><code>SecOpsToolkit</code></a></strong>
      <br><br>
      Custom Google SecOps SOAR integration bundling administrative actions and scheduled jobs:
      <ul>
        <li><code>Ping</code> — connectivity and credential verification action</li>
        <li><code>ScheduledQueryJob</code> — automated scheduled queries and reporting</li>
        <li><code>RulesMonitoring</code> — detection rule health and deployment tracking</li>
        <li><code>BindplaneAgentsExportSync</code> — synchronize BindPlane agent inventories</li>
      </ul>
    </td>
  </tr>
</table>

## Extensions

Editor extensions for authoring Google SecOps configurations. See [`extensions/`](./extensions/).

| Extension | Description |
| --- | --- |
| [`secops-grok-language`](./extensions/secops-grok-language/) | Visual Studio Code extension for Google SecOps Grok parser syntax highlighting and formatting |

## Contributing and license

See [CONTRIBUTING.md](./CONTRIBUTING.md) for local validation and pull request guidelines. This repository is licensed under the [Apache License 2.0](./LICENSE).
