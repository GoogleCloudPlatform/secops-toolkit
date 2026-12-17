# SecOps Toolkit Foundation

Deploy a production-ready Google Security Operations (Google SecOps) environment in a new or existing Google Cloud organization by using Terraform and YAML resource factories.

SecOps Toolkit Foundation codifies Google Cloud Professional Services best practices into two repeatable stages that align with the [Cloud Foundation Fabric](https://github.com/GoogleCloudPlatform/cloud-foundation-fabric) (FAST) landing zone architecture.

![SecOps Toolkit Foundation Overview](stages.png)

## Guiding principles

### Integration with Google Cloud and FAST

Google SecOps runs on Google Cloud and relies on a linked Google Cloud project for Identity and Access Management (IAM), billing, Cloud KMS encryption, VPC Service Controls, and Cloud Monitoring.

- **Landing zone boundaries**: Use [Cloud Foundation Fabric FAST](https://github.com/GoogleCloudPlatform/cloud-foundation-fabric/tree/master/fast) to deploy and govern your broader Google Cloud organization. Use SecOps Toolkit Foundation to bootstrap and operate the Google SecOps portion of that organization.
- **Flexible placement**: Stage 0 supports creating a new SecOps folder under the organization root or under an existing FAST folder (for example, a Security folder), placing the project directly under an existing parent, or reusing an existing project.

### Security-first design

SecOps Toolkit Foundation enforces least-privilege defaults across both stages:

- **Zero static keys by default**: The `iam.disableServiceAccountKeyCreation` organization policy stays enforced unless you explicitly opt in for legacy key-based integrations such as Google Workspace Domain-Wide Delegation.
- **Scoped access control**: Stage 1 provisions additive IAM bindings, 14 least-privilege custom SecOps roles (SIEM, composable SOAR personas, Ingestion API, Detection-as-Code, and Response-as-Code), [Workforce Identity Federation](https://cloud.google.com/iam/docs/workforce-identity-federation) or Cloud Identity group assignments, and [IAM Conditions](https://cloud.google.com/iam/docs/conditions-overview) for Data RBAC scopes.
- **Dry-run-first VPC Service Controls**: Stage 0 deploys VPC Service Controls perimeters in dry-run mode (`enforce = false`) so you can audit violations in Cloud Audit Logs before enforcing the perimeter.

### Resource factories

Both stages use the declarative resource factory pattern from Cloud Foundation Fabric (see [Resource Factories: A descriptive approach to Terraform](https://medium.com/google-cloud/resource-factories-a-descriptive-approach-to-terraform-581b3ebb59c)):

- Stage [0-project](./0-project/) reads YAML definitions under `vpcsc/` to generate Access Context Manager access levels and conditional ingress and egress policies.
- Stage [1-secops](./1-secops/) consumes YAML definitions for custom IAM roles and optional starter YARA-L rules, reference lists, and data tables.

## Deployment lifecycle

Provisioning a Google SecOps tenant follows a three-step workflow documented in [Link a Google SecOps instance to Google Cloud](https://cloud.google.com/chronicle/docs/onboard/link-chronicle-cloud):

1. **Step 1 — Stage 0: Environment preparation (`0-project`, automated with Terraform)**: Create or reuse the Google Cloud project (and optional SecOps folder), enable `chronicle.googleapis.com`, configure Essential Contacts, grant onboarding IAM roles to your onboarding group, and optionally provision Customer-Managed Encryption Keys (CMEK), VPC Service Controls, and organization-level Workforce Identity Federation.
2. **Step 2 — Tenant provisioning and onboarding (manual in the Google Cloud console)**: Provision the Google SecOps instance through the Google onboarding activation link sent to your onboarding SME (this provisioning step cannot be automated by using Terraform). Select the `project_id` and optional `kms_key_id` output by Stage 0, link your identity provider (Cloud Identity or Workforce Identity Federation), and record the resulting SecOps `customer_id` and `region`.
3. **Step 3 — Stage 1: SecOps configuration (`1-secops`, automated with Terraform)**: Configure least-privilege custom roles, additive IAM and Data RBAC labels and scopes, native Terraform SOAR resources (environments, case stages, and case close definitions), custom log types, third-party and webhook feeds, Secret Manager storage, and Cloud Monitoring dashboards and alerts.

| Lifecycle Step | Execution | Directory / Tool | Responsibility | Key Outputs for Next Step |
|---|---|---|---|---|
| **1. Stage 0** | Automated (Terraform) | [0-project](./0-project/) | Folder and project setup, Chronicle API, onboarding IAM, optional CMEK, VPC-SC, and Workforce Identity Federation | `project_id`, `project_number`, `kms_key_id`, `chronicle_service_agent`, `workforce_pool_id` |
| **2. Tenant Provisioning** | **Manual** | Google Cloud console / Onboarding link | Provision the Google SecOps instance and bind it to the GCP project, CMEK key, and IdP | `customer_id`, `region` |
| **3. Stage 1** | Automated (Terraform) | [1-secops](./1-secops/) | Custom roles, IAM and Data RBAC, SOAR setup, feeds, Secret Manager, Cloud Monitoring | `custom_roles`, `environments`, `monitoring_dashboard_id`, `webhook_feeds` |

## Choosing the right SecOps Toolkit components

Use this matrix to combine SecOps Toolkit Foundation with other components in this repository:

| Requirement | Recommended Component |
|---|---|
| Standard single-tenant or per-environment SecOps deployment | [foundation/0-project](./0-project/) and [foundation/1-secops](./1-secops/) |
| Folder-scoped GCP log, Cloud Asset Inventory, and SCC ingestion in a multi-tenant GCP organization | [blueprints/secops-tenant](../blueprints/secops-tenant/) (complements Foundation) |
| Standalone Cloud Monitoring dashboard and alerts on an existing SecOps project | [blueprints/secops-monitoring](../blueprints/secops-monitoring/) (reused automatically by Stage 1) |
| Ongoing Day-2 CI/CD management of YARA-L rules, parsers, SOAR playbooks, and native dashboards | [pipelines/detection-as-code](../pipelines/detection-as-code/), [pipelines/parsers-as-code](../pipelines/parsers-as-code/), [pipelines/response-as-code](../pipelines/response-as-code/), and [pipelines/dashboards-as-code](../pipelines/dashboards-as-code/) |

For detailed prerequisites, IAM permissions, and step-by-step instructions, see the stage READMEs in [0-project](./0-project/) and [1-secops](./1-secops/).
