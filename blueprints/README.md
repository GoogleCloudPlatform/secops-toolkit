# SecOps blueprints

Standalone Terraform blueprints and tools for deploying and operating Google Security Operations (Google SecOps) components.

| Blueprint | Category | Description |
| --- | --- | --- |
| [`secops-monitoring`](./secops-monitoring/) | Observability | Two Cloud Monitoring dashboards plus Tier 1 and Tier 2 alert policies for ingestion, feeds, parsers, agents, CMEK, Chronicle APIs, rule guardrails, and audit governance |
| [`secops-tenant`](./secops-tenant/) | Tenant setup | Single-tenant provisioning, folder-scoped GCP log ingestion, rules, reference lists, and Data RBAC |
| [`secops-tenant-factory`](./secops-tenant-factory/) | Tenant setup | YAML-driven multi-tenant factory built on the `secops-tenant` blueprint |
| [`bindplane-gce`](./bindplane-gce/) | Log collection | Containerized BindPlane OP configuration for Container-Optimized OS on Compute Engine |
| [`bindplane-gke`](./bindplane-gke/) | Log collection | Scalable BindPlane OP management console on GKE with Cloud SQL and Pub/Sub |
| [`secops-gke-forwarder`](./secops-gke-forwarder/) | Log collection | Multi-tenant Google SecOps forwarder deployment on GKE |
| [`secops-archiver`](./secops-archiver/) | Data pipelines | Automated raw log export from Google SecOps to Cloud Storage for long-term retention |
| [`secops-anonymization-pipeline`](./secops-anonymization-pipeline/) | Data pipelines | Raw log export, optional anonymization, and re-import into another Google SecOps tenant |
| [`secops-ai-migration-helper`](./secops-ai-migration-helper/) | Migration | Prototype GenAI workflow for migrating SIEM detection rules to YARA-L |
