# SecOps blueprints

Standalone Terraform blueprints and tools for deploying and operating Google Security Operations (Google SecOps) components.

| Blueprint | Description | Diagram |
| --- | --- | :---: |
| **[`secops-monitoring`](./secops-monitoring/)**<br>*Observability* | Cloud Monitoring dashboard and 10 alert policies for ingestion, forwarders, and Chronicle API health | [<img src="./secops-monitoring/images/data_ingestion.png" alt="SecOps Monitoring dashboard" width="260">](./secops-monitoring/) |
| **[`secops-tenant`](./secops-tenant/)**<br>*Tenant setup* | Single-tenant provisioning, folder-scoped GCP log ingestion, rules, reference lists, and Data RBAC | [<img src="./secops-tenant/images/diagram.png" alt="SecOps Tenant diagram" width="260">](./secops-tenant/) |
| **[`secops-tenant-factory`](./secops-tenant-factory/)**<br>*Tenant setup* | YAML-driven multi-tenant factory built on the `secops-tenant` blueprint | [<img src="./secops-tenant-factory/images/diagram.png" alt="SecOps Tenant Factory diagram" width="260">](./secops-tenant-factory/) |
| **[`bindplane-gce`](./bindplane-gce/)**<br>*Log collection* | Containerized BindPlane OP configuration for Container-Optimized OS on Compute Engine | [<img src="./bindplane-gce/images/diagram.png" alt="BindPlane OP on Compute Engine diagram" width="260">](./bindplane-gce/) |
| **[`bindplane-gke`](./bindplane-gke/)**<br>*Log collection* | Scalable BindPlane OP management console on GKE with Cloud SQL and Pub/Sub | [<img src="./bindplane-gke/images/diagram.png" alt="BindPlane OP on GKE diagram" width="260">](./bindplane-gke/) |
| **[`secops-gke-forwarder`](./secops-gke-forwarder/)**<br>*Log collection* | Multi-tenant Google SecOps forwarder deployment on GKE | [<img src="./secops-gke-forwarder/images/diagram.png" alt="SecOps GKE Forwarder diagram" width="260">](./secops-gke-forwarder/) |
| **[`secops-archiver`](./secops-archiver/)**<br>*Data pipelines* | Automated raw log export from Google SecOps to Cloud Storage for long-term retention | [<img src="./secops-archiver/images/diagram.png" alt="SecOps Archiver diagram" width="260">](./secops-archiver/) |
| **[`secops-anonymization-pipeline`](./secops-anonymization-pipeline/)**<br>*Data pipelines* | Raw log export, optional anonymization, and re-import into another Google SecOps tenant | [<img src="./secops-anonymization-pipeline/images/diagram.png" alt="SecOps Anonymization Pipeline diagram" width="260">](./secops-anonymization-pipeline/) |
| **[`secops-ai-migration-helper`](./secops-ai-migration-helper/)**<br>*Migration* | Prototype GenAI workflow for migrating SIEM detection rules to YARA-L | [<img src="./secops-ai-migration-helper/misc/yaral/images/steps_overview.png" alt="SecOps AI Migration Helper workflow" width="260">](./secops-ai-migration-helper/) |
