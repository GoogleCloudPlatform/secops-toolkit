# SecOps Toolkit Foundation — Stage 1: SecOps setup

Bootstrap a newly provisioned Google Security Operations (Google SecOps) instance with least-privilege IAM, dedicated Ingestion API credentials, Chronicle audit logs, Data RBAC, SOAR case management taxonomy, automated log feeds, Secret Manager storage, optional Day-2 CI/CD automation, optional GCS ingestion staging, and Cloud Monitoring.

Stage 1 uses native GA `hashicorp/google` (`>= 8.10.0`) Chronicle resources for Data RBAC, feeds, rules, data tables, SOAR environments, case stages, case close definitions, case tags, SOAR networks, watchlists, custom lists, and BigQuery export, reserving `magodo/restful` only for APIs without native Terraform resources (custom log types and webhook secret generation).

![Google SecOps Stage 1 Architecture](images/diagram.png)

<!-- BEGIN TOC -->
- [Design overview](#design-overview)
- [Prerequisites and required IAM roles](#prerequisites-and-required-iam-roles)
- [Quick start](#quick-start)
- [Custom roles](#custom-roles)
  - [SIEM and unified custom roles](#siem-and-unified-custom-roles)
  - [Composable SOAR and CI/CD custom roles](#composable-soar-and-cicd-custom-roles)
  - [Recommended team role mapping](#recommended-team-role-mapping)
- [Customizations](#customizations)
  - [IAM and Data RBAC](#iam-and-data-rbac)
  - [Ingestion API service accounts and Secret Manager](#ingestion-api-service-accounts-and-secret-manager)
  - [Optional Day-2 automation service accounts and WIF](#optional-day-2-automation-service-accounts-and-wif)
  - [Optional GCS ingestion staging bucket](#optional-gcs-ingestion-staging-bucket)
  - [Chronicle Data Access audit logs](#chronicle-data-access-audit-logs)
  - [Starter rules, reference lists, and data tables (opt-in)](#starter-rules-reference-lists-and-data-tables-opt-in)
  - [Third-party and webhook feeds](#third-party-and-webhook-feeds)
  - [SOAR configuration and optional starter baseline](#soar-configuration-and-optional-starter-baseline)
  - [Optional Chronicle enablers (watchlists, custom lists, and BigQuery export)](#optional-chronicle-enablers-watchlists-custom-lists-and-bigquery-export)
  - [SIEM custom log types](#siem-custom-log-types)
  - [Cloud Monitoring](#cloud-monitoring)
- [Files](#files)
- [Variables](#variables)
- [Outputs](#outputs)
<!-- END TOC -->

## Design overview

Stage 1 configures a single Google SecOps tenant on top of the Google Cloud project prepared in [Stage 0](../0-project/) and linked during Step 2 manual tenant provisioning:

- **Minimal conditional API enablement**: Enables only the APIs required for active features (`monitoring.googleapis.com`, `logging.googleapis.com` when log-based monitoring alerts are enabled, `apikeys.googleapis.com`, `secretmanager.googleapis.com`, `storage.googleapis.com`, WIF APIs, and Workspace APIs).
- **Additive IAM and 14 least-privilege custom roles**: Creates 14 custom roles in `data/custom_roles/` (global and Data RBAC-scoped SIEM personas, composable SOAR personas, `SecOpsIngestionAPI`, `SecOpsDetectionAsCode`, and `SecOpsResponseAsCode`) and binds all predefined and custom roles additively to prevent Terraform drift.
- **Out-of-the-box Ingestion API service account**: Provisions a dedicated keyless `secops-ingestion-api` service account bound to `SecOpsIngestionAPI`, with opt-in static JSON key creation stored in regional Secret Manager (`v60.0.0`) and optional per-stage CMEK.
- **Chronicle API Data Access audit logs**: Enables `ADMIN_READ`, `DATA_READ`, and `DATA_WRITE` audit logging on `chronicle.googleapis.com` by default.
- **Cloud Monitoring in silent mode by default**: Delegates to [blueprints/secops-monitoring](../../blueprints/secops-monitoring/) to deploy two dashboards (ingestion health and platform health) plus Tier 1 and Tier 2 operational alert policies (notifications stay disabled until channels or email addresses are configured).
- **Data RBAC**: Provisions `google_chronicle_data_access_label` and `google_chronicle_data_access_scope` resources (supporting both allowed and denied labels) and attaches conditional `roles/chronicle.restrictedDataAccess` bindings.
- **Native SOAR configuration and optional baseline**: Provisions `google_chronicle_environment`, `google_chronicle_case_stage_definition`, `google_chronicle_case_close_definition`, `google_chronicle_case_tag_definition`, and `google_chronicle_soar_network` resources, plus an opt-in starter taxonomy (`soar_baseline_config`).
- **Optional Day-2 automation and WIF**: Optionally provisions least-privilege service accounts for SecOps Toolkit pipelines (`detection-as-code`, `parsers-as-code`, `response-as-code`, and `dashboards-as-code`) and an optional Workload Identity Federation pool and OIDC provider.
- **Optional GCS staging bucket**: Provisions a hardened Cloud Storage staging bucket for batch log feeds with auto-delete lifecycle and optional per-stage CMEK.
- **Optional Chronicle enablers**: Ready-to-use native GA variables for `google_chronicle_watchlist`, `google_chronicle_custom_list`, and `google_chronicle_big_query_export`.
- **Automated feeds and SIEM custom log types**: Configures Google Workspace (6 feeds), Microsoft Entra ID / Azure AD (3 feeds), Okta (2 feeds), HTTPS push webhooks, and create-only `*_CUSTOM` log types.
- **Opt-in starter rules and data tables**: Uses [secops-rules](../../modules/secops-rules/) and [secops-data-tables](../../modules/secops-data-tables/) only when `factories_config` paths are explicitly configured.

## Prerequisites and required IAM roles

Before running Stage 1, complete [Stage 0](../0-project/) and Step 2 manual tenant provisioning so you have `project_id`, `secops_instance_config.customer_id`, and `secops_instance_config.region`.

Grant the automation service account (recommended through provider impersonation) or operator running Stage 1 the following least-privilege roles on the SecOps project:

| Role | Purpose |
|---|---|
| `roles/chronicle.admin` | Managing Data RBAC, feeds, SOAR resources, watchlists, custom lists, BigQuery export, custom log types, rules, and data tables |
| `roles/iam.roleAdmin` | Creating and updating the 14 custom SecOps IAM roles |
| `roles/resourcemanager.projectIamAdmin` | Managing additive IAM bindings, conditional Data RBAC bindings, and Chronicle Data Access audit logs |
| `roles/serviceusage.serviceUsageAdmin` | Enabling feature-specific Google Cloud APIs |
| `roles/iam.serviceAccountAdmin` | Creating Ingestion API, Workspace, and optional Day-2 automation service accounts |
| `roles/iam.serviceAccountKeyAdmin` | Creating service account keys only when `create_key = true` or `third_party_integration_config.workspace` is set |
| `roles/iam.workloadIdentityPoolAdmin` | Creating the optional Workload Identity Pool and OIDC provider (only when `automation_config.wif_config.enabled = true`) |
| `roles/secretmanager.admin` | Creating regional secrets for webhook API keys, webhook secrets, Workspace keys, and opt-in Ingestion API keys |
| `roles/serviceusage.apiKeysAdmin` | Creating the Chronicle-restricted API key for webhook feeds (when `webhook_feeds_config` is non-empty) |
| `roles/storage.admin` | Creating the optional GCS ingestion staging bucket (when `gcs_ingestion_bucket_config.enabled = true`) |
| `roles/monitoring.editor` | Deploying the Cloud Monitoring dashboard, notification channels, and alert policies (when `monitoring_config.enabled = true`) |

## Quick start

1. Copy the sample variables file (and optionally `backend.tf.sample` for GCS remote state):

   ```shell
   cp terraform.tfvars.sample terraform.tfvars
   # Optional: cp backend.tf.sample backend.tf
   ```

2. Populate `project_id` (from Stage 0 output) and `secops_instance_config` (from Step 2 provisioning) in `terraform.tfvars`.

3. Optionally configure provider service account impersonation in a local `providers.tf` override (recommended for team operations):

   ```hcl
   provider "google" {
     impersonate_service_account = "secops-automation@example-prod-secops-0.iam.gserviceaccount.com"
   }

   provider "google-beta" {
     impersonate_service_account = "secops-automation@example-prod-secops-0.iam.gserviceaccount.com"
   }
   ```

4. Initialize, plan, and apply:

   ```shell
   terraform init
   terraform plan
   terraform apply
   ```

## Custom roles

Stage 1 consumes the 14 YAML files in [data/custom_roles](./data/custom_roles/) to create least-privilege project custom roles aligned with Google Cloud IAM Feature RBAC, Data RBAC, and the [SOAR permissions to IAM migration](https://cloud.google.com/chronicle/docs/soar/admin-tasks/advanced/migrate-soar-permissions-iam).

Google SecOps access control spans three complementary layers:

1. **Feature RBAC (Cloud IAM)**: Custom or predefined `roles/chronicle.*` roles control UI modules and Chronicle API methods.
2. **Data RBAC (Cloud IAM and SIEM Scopes)**: Global SIEM roles include `chronicle.globalDataAccessScopes.permit`. Scoped SIEM roles and all composable SOAR and CI/CD roles (`SecOpsSOAR*`, `SecOpsDetectionAsCode`, and `SecOpsResponseAsCode`) omit `chronicle.globalDataAccessScopes.permit`, allowing you to pair them with either `roles/chronicle.globalDataAccess` or conditional `roles/chronicle.restrictedDataAccess` bindings (`scopes` in `var.iam`).
3. **SOAR operational scope (Group Mapping)**: Human groups and service accounts calling SOAR APIs must also be mapped in **Settings > Access Management > Group Mapping** to assign **SOC Roles** and **Environments**.

None of the custom roles grant `chronicle.dataAccessScopes.update`, `chronicle.instances.update`, `chronicle.environments.update`, `chronicle.socRoles.update`, or `chronicle.legacySoarIdpMappingGroups.update`, preventing privilege escalation.

### SIEM and unified custom roles

All six human SIEM roles include the mandatory SOAR platform baseline permissions from [Map SOAR permissions to IAM](https://cloud.google.com/chronicle/docs/soar/admin-tasks/advanced/map-soar-permissions-to-iam) so principals do not encounter UI shell errors after SOAR IAM migration. `SecOpsSOCAnalyst` and `SecOpsDetectionEngineer` (and their scoped variants) also include read-only Detection View permissions.

| Feature | Resource Group | `SecOpsOnboardingEngineer` / Scoped | `SecOpsDetectionEngineer` / Scoped | `SecOpsSOCAnalyst` / Scoped | `SecOpsIngestionAPI` |
|---|---|---|---|---|---|
| Global Scope | `GlobalDataAccessScopes` | view / none | view / none | view / none | none |
| Basic Instance and SOAR Shell | `Projects`, `Instances`, `PreferenceSets`, SOAR baseline | view (+ agent auth) | view | view | none |
| Data RBAC | `DataAccessLabels`, `DataAccessScopes` | view + permit | view + permit | view + permit | none |
| Ingestion API | `Logs.import`, `Events.import`, `Entities.import` | none | none | none | import |
| Forwarders and Feeds | `Collectors`, `Forwarders`, `Feeds`, `LogTypes` | admin (+ Content Hub search) | none | none | none |
| Parsers | `Parsers`, `ParserExtensions`, `ValidationReports` | admin | none | none | none |
| Curated Detections | `CuratedRules`, `CuratedRuleSetDeployments`, `FindingsRefinements` | none | admin | view | none |
| Risk Analytics | `Entities`, `RiskConfigs`, `Watchlists`, `EnrichmentControls` | view | admin (view entities) | view | none |
| Rules, Tags, and Retrohunts | `Rules`, `RuleDeployments`, `Tags`, `Retrohunts`, `Iocs` | none | admin | view | none |
| Reference Lists and Data Tables | `ReferenceLists`, `DataTables`, `DataTableRows` | none | admin (sync and async bulk) | view | none |
| Detection View (Cases) | `Cases`, `CaseAlerts`, `CaseDetections`, `CaseEvidenceDatas`, `LegacyPlaybooks` | none | view | view | none |
| Dashboards and Content Hub | `Dashboards`, `NativeDashboards`, `FeaturedContent*` | admin | admin (+ Content Hub) | view (+ copy) | none |
| Search and Gemini | `Events`, `Entities`, `Operations`, `SearchQueries`, `AIS`, `Conversations` | view (+ ops admin) | view (+ ops admin) | view | none |

### Composable SOAR and CI/CD custom roles

All composable SOAR and CI/CD roles omit `chronicle.globalDataAccessScopes.permit` and `chronicle.dataAccessScopes.permit` so you can combine them cleanly with global or Data RBAC-scoped SIEM roles.

| Custom Role | Target Persona or Pipeline | Included Capabilities | Excluded Boundaries |
|---|---|---|---|
| `SecOpsSOARViewer` | Auditors, executives, read-only stakeholders | Read-only Cases, Case Wall, Playbooks, SOAR Search, Entity Explorer, Workdesk, Dashboards, Reports (including Agentic Reports), and Content Hub view | No case triage, no comments or chat, no manual actions, no playbook edits, no IDE, no Settings |
| `SecOpsSOARAnalyst` | SOC Tier 1 and Tier 2 analysts, incident responders | Full Case Management triage, Case Wall comments and attachments, Case Chat, Manual Actions and Cases, Workdesk (Tasks, Workspace, Pending Actions), Entity Explorer updates, SLA actions, Share Filters, Agentic Case Reports (generate and publish), and playbook attach, rerun, and action response | Cannot edit or delete playbooks, no Connectors, Jobs, Webhooks, or Remote Agents, no IDE, no Settings |
| `SecOpsSOARManager` | SOC leads, incident commanders, SOC managers | Superset of `SecOpsSOARAnalyst` plus Announcements management, Dashboards, Reports, Advanced Reports, and Agentic Report Templates CRUD, and read-only SOAR Settings and SOAR Audits | Cannot edit SOAR Settings, Environments, IdP Mappings, SOC Roles, Playbooks, or IDE |
| `SecOpsSOAREngineer` | Production SOAR and automation engineers | Playbook authoring and folders, Content Hub integrations and power-ups install and configuration, Connectors, Jobs, Webhooks, Remote Agents, Ontology, Views, Case and Alert Simulation, and Dashboards and Reports editing | No IDE custom Python code execution (which spans all SOAR environments globally), no SOAR Settings, Environments, SOC Roles, or IdP Mapping admin |
| `SecOpsSOARDeveloper` | Pre-production SOAR integration and custom code developers | Full SOAR IDE (custom integrations, actions, managers, connectors, jobs, logical operators, transformers, and revisions) plus Playbooks, Content Hub, Connectors, Jobs, Webhooks, Remote Agents, Ontology, and Simulation | Isolated from `SecOpsSOAREngineer` because IDE custom code executes across all environments; excludes SOAR Settings, Users, Environments, and IdP Mapping admin |
| `SecOpsDetectionAsCode` | `pipelines/detection-as-code` and `pipelines/detection-as-code-multitenant` CI/CD SAs | YARA-L rules CRUD and verification, rule deployments, rule tags, curated rule set deployments, reference lists, data tables and sync/async bulk rows, Data RBAC scope lookup, and operations | No UDM or raw log search, no SOAR access, no dashboards or feeds; pair with `roles/chronicle.globalDataAccess` for global rules or conditional `roles/chronicle.restrictedDataAccess` for scoped rules |
| `SecOpsResponseAsCode` | `pipelines/response-as-code` CI/CD SA | Playbook pull, sync, export, import, update, delete, and category management through Chronicle REST APIs (17 permissions) | No SIEM access, no Case triage, no IDE, Connectors, or Settings admin |

### Recommended team role mapping

Use this matrix to assign Cloud IAM roles and SOAR Group Mapping parameters for teams adopting Google SecOps:

| Team or Persona | `var.iam` Roles (or `secops_group_principals`) | `var.iam` Scopes | SOAR Group Mapping |
|---|---|---|---|
| SOC Analyst (Tier 1 or Tier 2, Scoped) | `["SecOpsScopedSOCAnalyst", "SecOpsSOARAnalyst"]` | `["corp_scope"]` | SOC Role: `Tier 1` or `Tier 2`; Environment: Assigned |
| SOC Analyst (Tier 2 or Tier 3, Global) | `["SecOpsSOCAnalyst", "SecOpsSOARAnalyst"]` | `[]` | SOC Role: `Tier 2` or `Tier 3`; Environment: Global |
| SOC Lead or Manager | `["SecOpsSOCAnalyst", "SecOpsSOARManager"]` | `[]` | SOC Role: `SOC Manager`; Environment: Global |
| Detection Engineer | `["SecOpsDetectionEngineer", "SecOpsSOARViewer"]` (or `["SecOpsDetectionEngineer"]`) | `[]` (or scoped) | SOC Role: `Tier 2`; Environment: Assigned |
| Onboarding or Data Engineer | `["SecOpsOnboardingEngineer"]` | `[]` (or scoped) | SOC Role: `Tier 1` or custom; Environment: Assigned |
| SOAR Engineer (Production) | `["SecOpsSOCAnalyst", "SecOpsSOAREngineer"]` | `[]` | SOC Role: `Administrator` or `SOAR Engineer`; Environment: Assigned |
| SOAR Developer (Pre-production) | `["SecOpsSOARDeveloper"]` | `[]` | SOC Role: `Administrator` or `SOAR Engineer`; Environment: All (IDE is global) |
| Auditor or Executive | `["SecOpsSOCAnalyst", "SecOpsSOARViewer"]` | `[]` (or scoped) | SOC Role: `CISO` or custom Viewer; Environment: Assigned |
| SOAR Admin (SOAR-only) | `secops_group_principals.soar_admins` (`roles/chronicle.soarAdmin`; pair with `SecOpsSOCAnalyst` if Detection View Graph tab access is needed) | `[]` | SOC Role: `Administrator`; Environment: `All Environments` |
| Platform Admin (Full SIEM and SOAR) | `secops_group_principals.admins` (`roles/chronicle.admin`) | `[]` | SOC Role: `Administrator`; Environment: `All Environments` |
| Detection-as-Code CI/CD SA | `["SecOpsDetectionAsCode", "roles/chronicle.globalDataAccess"]` (default in `automation_config`) | `[]` (or scoped without `globalDataAccess`) | Not required for SIEM-only rules and data tables |
| Response-as-Code CI/CD SA | `["SecOpsResponseAsCode"]` (default in `automation_config`) | `[]` | Map SA email to automation SOC Role and target environment(s) |
| SOAR Remote Agent SA | `["roles/chronicle.soarRemoteAgent"]` (predefined) | `[]` | Configure with Google Cloud SA authentication for Remote Agent v2.6.2+ |

For Security Command Center Enterprise customers, Google Cloud also provides the predefined `roles/chronicle.soarThreatManager` and `roles/chronicle.soarVulnerabilityManager` roles.

## Customizations

### IAM and Data RBAC

Configure predefined group access with `secops_group_principals` and granular custom role or Data RBAC assignments with `secops_data_rbac_config` and `iam`:

```hcl
secops_group_principals = {
  admins      = ["secops-admins@example.com"]
  editors     = ["secops-engineers@example.com"]
  viewers     = ["secops-viewers@example.com"]
  soar_admins = ["secops-soar-admins@example.com"]
}

secops_data_rbac_config = {
  labels = {
    corp = {
      description = "Corporate domain logs"
      label_id    = "corp"
      udm_query   = "principal.hostname=\"corp.example.com\""
    }
  }
  scopes = {
    corp_scope = {
      description = "Corporate SOC scope"
      scope_id    = "corp_scope"
      allowed_data_access_labels = [{
        data_access_label = "corp"
      }]
    }
  }
}

iam = {
  "group:secops-detection-engineers@example.com" = {
    roles = ["SecOpsDetectionEngineer", "SecOpsSOARViewer"]
  }
  "group:secops-corp-analysts@example.com" = {
    roles  = ["SecOpsScopedSOCAnalyst", "SecOpsSOARAnalyst"]
    scopes = ["corp_scope"]
  }
}
```

When `scopes` is non-empty for a principal, Stage 1 creates an additive `roles/chronicle.restrictedDataAccess` binding with a CEL IAM condition restricting access to those scopes. Input validation rejects pairing `scopes` with unscoped global custom roles.

### Ingestion API service accounts and Secret Manager

Stage 1 provisions a default keyless `secops-ingestion-api` service account bound to the `SecOpsIngestionAPI` custom role (`chronicle.entities.import`, `chronicle.events.import`, `chronicle.logs.import`).

For Google Cloud workloads (GKE Bindplane, GCE Forwarders, or Cloud Run), attach the service account directly or bind `wif_principals` without static keys. For external or on-premises collectors that require a JSON key, set `create_key = true` (requires `allow_service_account_key_creation = true` in Stage 0) to generate and store the key in regional Secret Manager (`secops-ingestion-api-key-<key>`):

```hcl
ingestion_api_config = {
  enabled = true
  service_accounts = {
    bindplane = {
      name           = "secops-ingestion-bindplane"
      display_name   = "SecOps Ingestion API (Bindplane)"
      create_key     = false
      wif_principals = ["principal://iam.googleapis.com/projects/123456789012/locations/global/workloadIdentityPools/example-pool/subject/ns/bindplane/sa/collector"]
    }
    onprem_forwarder = {
      name             = "secops-ingestion-forwarder"
      display_name     = "SecOps Ingestion API (On-Prem Forwarder)"
      create_key       = true
      secret_accessors = ["group:secops-onboarding@example.com"]
    }
  }
}
```

To encrypt Stage 1 Secret Manager secrets with a customer-managed key, set `secrets_config.kms_key_id` (or `kms_key_id` on an individual ingestion service account).

### Optional Day-2 automation service accounts and WIF

Both pipeline service accounts and Workload Identity Federation (WIF) are **disabled by default**. Enable `automation_config` to provision least-privilege CI/CD service accounts for SecOps Toolkit Day-2 pipelines (`detection-as-code`, `parsers-as-code`, `response-as-code`, and `dashboards-as-code`) and optionally create a WIF pool and OIDC provider (`github`, `gitlab`, `terraform`, or custom `issuer_uri`):

```hcl
automation_config = {
  enabled = true
  pipelines = {
    detection_as_code = {
      enabled          = true
      name             = "secops-dac"
      roles            = ["SecOpsDetectionAsCode", "roles/chronicle.globalDataAccess"]
      wif_repositories = ["example-org/secops-detections"]
    }
    parsers_as_code = {
      enabled          = true
      name             = "secops-pac"
      roles            = ["SecOpsOnboardingEngineer"]
      wif_repositories = ["example-org/secops-parsers"]
    }
    response_as_code = {
      enabled          = true
      name             = "secops-rac"
      roles            = ["SecOpsResponseAsCode"]
      wif_repositories = ["example-org/secops-response"]
    }
  }
  wif_config = {
    enabled             = true
    pool_id             = "secops-cicd"
    provider_id         = "github"
    provider_template   = "github"
    attribute_condition = "assertion.repository_owner == 'example-org'"
  }
}
```

To reuse an existing Workload Identity Pool managed in another project or FAST stage, set `wif_config.existing_pool_name` instead of creating a new pool.

### Optional GCS ingestion staging bucket

Enable `gcs_ingestion_bucket_config` to create a uniform-access, public-access-prevented Cloud Storage bucket for batch or SaaS log ingestion feeds with automatic object expiration. CMEK encryption is optional per stage: leave `kms_key_id = null` for Google-managed encryption, or pass a KMS key ID (such as Stage 0's `kms_key_id` output):

```hcl
gcs_ingestion_bucket_config = {
  enabled            = true
  lifecycle_age_days = 30
  kms_key_id         = "projects/example-prod-secops-0/locations/europe-west1/keyRings/secops-keyring/cryptoKeys/secops-key"
  readers            = ["serviceAccount:chronicle-gcs-feed@example-prod-secops-0.iam.gserviceaccount.com"]
  writers            = ["serviceAccount:log-exporter@example-prod-secops-0.iam.gserviceaccount.com"]
}
```

### Chronicle Data Access audit logs

By default, `audit_logs_config` enables `ADMIN_READ`, `DATA_READ`, and `DATA_WRITE` Data Access audit logs on `chronicle.googleapis.com` for the SecOps project. Customize log types, add `exempted_members`, or disable audit logging by setting `audit_logs_config`:

```hcl
audit_logs_config = {
  enabled          = true
  admin_read       = true
  data_read        = true
  data_write       = true
  exempted_members = []
}
```

### Starter rules, reference lists, and data tables (opt-in)

Starter content deployment is **disabled by default** so production tenants do not unintentionally deploy sample rules. To deploy starter rules or data tables by using Terraform, set `factories_config`:

```hcl
factories_config = {
  rules            = "./data/secops_rules.yaml"
  rules_defs       = "./data/rules"
  data_tables      = "./data/secops_data_tables.yaml"
  data_tables_defs = "./data/data_tables"
}
```

> [!TIP]
> For Day-2 detection engineering with PR reviews, rule validation, tags, and release workflows, leave `factories_config` empty in Stage 1 and manage detections through [pipelines/detection-as-code](../../pipelines/detection-as-code/).

### Third-party and webhook feeds

Configure Google Workspace, Microsoft Entra ID (Azure AD), and Okta feeds through `third_party_integration_config`, and HTTPS push webhooks through `webhook_feeds_config`. For Entra ID and Okta, prefer `secret_manager_config` over inline credentials:

```hcl
third_party_integration_config = {
  workspace = {
    customer_id    = "C00000000"
    delegated_user = "secops-feed@example.com"
  }
  azure_ad = {
    tenant_id        = "00000000-0000-0000-0000-000000000000"
    retrieve_devices = true
    retrieve_groups  = true
    oauth_credentials = {
      client_id = "11111111-1111-1111-1111-111111111111"
    }
    secret_manager_config = {
      region      = "europe-west1"
      secret_name = "entra-id-client-secret"
    }
  }
  okta = {
    hostname                   = "example.okta.com"
    manager_id_reference_field = "managerId"
    secret_manager_config = {
      region      = "europe-west1"
      secret_name = "okta-api-token"
    }
  }
}

webhook_feeds_config = {
  custom_webhook = {
    display_name = "Custom Webhook Feed"
    log_type     = "OKTA"
  }
}
```

- **Google Workspace Domain-Wide Delegation**: Requires `allow_service_account_key_creation = true` in Stage 0. After applying Stage 1, copy the `workspace_service_account_client_id` output to configure Domain-Wide Delegation in Google Workspace Admin Console per the [Workspace ingestion guide](https://cloud.google.com/chronicle/docs/ingestion/default-parsers/collect-workspace-logs#configure_a_feed_in_to_ingest_logs).
- **Webhook credentials**: Stage 1 stores the Chronicle-restricted API key (`secops-feeds-api-key`) and each feed's generated webhook secret (`secops-webhook-secret-<feed_key>`) in regional Secret Manager (`var.regions.primary`).

### SOAR configuration and optional starter baseline

Enable `soar_baseline_config` to provision an opinionated SOC starter taxonomy (5 case stages, 9 close definitions across `MALICIOUS`/`NOT_MALICIOUS`/`MAINTENANCE`, starter case tags, and RFC 1918 internal network definitions), or define custom resources directly with `secops_envs`, `secops_case_stages`, `secops_case_close_definitions`, `secops_case_tags`, and `secops_soar_networks` (explicit user maps override baseline keys):

```hcl
soar_baseline_config = {
  enabled              = true
  default_environments = ["Default Environment"]
}

secops_envs = {
  prod_emea = {
    display_name       = "Production EMEA"
    description        = "Primary European production environment"
    contact            = "SOC Lead"
    contact_email      = "soc-emea@example.com"
    contact_phone      = "+390200000000"
    retention_duration = 12
    aliases            = ["prod-eu"]
  }
}

secops_soar_networks = {
  corp_vpc = {
    display_name = "Corp-VPC"
    address      = "10.200.0.0/16"
    environments = ["Default Environment"]
    priority     = 50
  }
}
```

- **Case stages**: `display_name` and `order` must be unique within the instance. On tenants that already contain default stages, keep `include_case_stages = false` or clear conflicting default stages before applying.
- **Close definitions**: Allowed `close_reason` values are `MALICIOUS`, `NOT_MALICIOUS`, `MAINTENANCE`, and `INCONCLUSIVE`.

### Optional Chronicle enablers (watchlists, custom lists, and BigQuery export)

Stage 1 includes ready-to-use optional variables for native GA Chronicle resources:

```hcl
secops_watchlists = {
  vip_users = {
    display_name       = "VIP Executives"
    description        = "High-value accounts with elevated risk score multiplier"
    multiplying_factor = 1.5
    pinned             = true
  }
}

secops_custom_lists = {
  approved_scanner = {
    category          = "Approved Scanners"
    entity_identifier = "203.0.113.10"
    environments      = ["Default Environment"]
  }
}

secops_bigquery_export = {
  enabled                  = true
  big_query_export_package = "BIG_QUERY_EXPORT_PACKAGE_ADVANCED"
  udm_events_settings = {
    enabled        = true
    retention_days = 90
  }
  rule_detections_settings = {
    enabled        = true
    retention_days = 365
  }
}
```

### SIEM custom log types

Register custom log types by using `secops_custom_logtypes`:

```hcl
secops_custom_logtypes = {
  INTERNAL_APP_CUSTOM = {
    log_type_label = "INTERNAL_APP_CUSTOM"
    display_name   = "Internal Application Logs"
    product_source = "Internal App Custom"
  }
}
```

- **Naming constraints**: `log_type_label` must match `^[A-Z0-9_]+_CUSTOM$`, and `product_source` must end with ` Custom`.
- **Rate limit and immutability**: The Chronicle API limits creation to **8 custom log types per hour** and does not support updating or deleting custom log types (`prevent_destroy = true`).

### Cloud Monitoring

Cloud Monitoring is **enabled by default in silent mode** (`monitoring_config.enabled = true`, `deploy_dashboard = true`, `deploy_platform_dashboard = true`, `notifications_enabled = null`), deploying two dashboards (**SecOps Ingestion, Feeds, and Health** and **SecOps API, Rules, and Platform Health**) and the Tier 1 and Tier 2 alert policies from [blueprints/secops-monitoring](../../blueprints/secops-monitoring/) without triggering notifications until you add `notification_emails`, `notification_channels`, `notification_channels_by_key`, or `existing_notification_channels`:

```hcl
monitoring_config = {
  enabled                   = true
  deploy_dashboard          = true
  deploy_platform_dashboard = true
  notification_emails       = ["soc-ops@example.com"]
  alerting_config = {
    secops_ingestion_quota = {
      yearly_quota_tb = 10
      quota_unit      = "TB"
    }
    high_latency = {
      threshold = 2
    }
  }
}
```

Use `monitoring_config.notification_channels_by_key`, `existing_notification_channels`, and `channel_routing` to route alerts by domain, priority, severity, or policy (with `sensitive_labels` for PagerDuty or Slack tokens). Because the default Tier 2 audit-log alerts create Cloud Logging notification rules, the deploying principal needs `logging.notificationRules.create` (included in `roles/logging.configWriter`) in addition to `roles/monitoring.alertPolicyEditor`.

<!-- TFDOC OPTS files:1 show_extra:1 exclude:3-secops-dev-providers.tf -->
<!-- BEGIN TFDOC -->
## Files

| name | description | modules | resources |
|---|---|---|---|
| [automation.tf](./automation.tf) | Optional Day-2 CI/CD automation service accounts and Workload Identity Federation bindings. | <code>iam-service-account</code> |  |
| [casestages.tf](./casestages.tf) | SecOps SOAR case stages (optional baseline merged with user definitions). |  | <code>google_chronicle_case_stage_definition</code> |
| [casetags.tf](./casetags.tf) | SecOps SOAR case tag definitions (optional baseline merged with user definitions). |  | <code>google_chronicle_case_tag_definition</code> |
| [closedefinition.tf](./closedefinition.tf) | SecOps SOAR case close definitions (optional baseline merged with user definitions). |  | <code>google_chronicle_case_close_definition</code> |
| [environments.tf](./environments.tf) | SecOps SOAR environments. |  | <code>google_chronicle_environment</code> |
| [feeds.tf](./feeds.tf) | Webhook, Microsoft Entra ID (Azure AD), and Okta SecOps feeds. | <code>secops-feeds</code> | <code>restful_operation</code> |
| [ingestion.tf](./ingestion.tf) | Dedicated Google SecOps Ingestion API service accounts and optional keys. | <code>iam-service-account</code> | <code>google_service_account_key</code> |
| [logtypes.tf](./logtypes.tf) | Custom SIEM log types (create-only REST resources). |  | <code>restful_resource</code> |
| [main.tf](./main.tf) | Project APIs, custom roles, IAM bindings, Chronicle audit logs, optional WIF pool, and webhook API key. | <code>project</code> | <code>google_apikeys_key</code> |
| [monitoring.tf](./monitoring.tf) | Cloud Monitoring dashboards and alerting using blueprints/secops-monitoring. | <code>secops-monitoring</code> |  |
| [outputs.tf](./outputs.tf) | Module outputs. |  |  |
| [secops-providers.tf](./secops-providers.tf) | SecOps REST provider configuration. |  |  |
| [secops.tf](./secops.tf) | SecOps Data RBAC, rules, reference lists, and data tables. | <code>secops-data-rbac</code> · <code>secops-data-tables</code> · <code>secops-rules</code> |  |
| [secops_enablers.tf](./secops_enablers.tf) | Optional native Chronicle watchlists, SOAR custom lists, and BigQuery export configuration. |  | <code>google_chronicle_big_query_export</code> · <code>google_chronicle_custom_list</code> · <code>google_chronicle_watchlist</code> |
| [secrets.tf](./secrets.tf) | Secret Manager storage for webhook API key, webhook secrets, Workspace SA key, and optional Ingestion API SA keys. | <code>secret-manager</code> |  |
| [soarnetworks.tf](./soarnetworks.tf) | SecOps SOAR internal network ranges (optional RFC 1918 baseline merged with user definitions). |  | <code>google_chronicle_soar_network</code> |
| [storage.tf](./storage.tf) | Optional Cloud Storage staging bucket for batch log ingestion feeds with optional per-stage CMEK. | <code>gcs</code> |  |
| [variables.tf](./variables.tf) | Module variables. |  |  |
| [versions.tf](./versions.tf) | Version pins. |  |  |
| [workspace.tf](./workspace.tf) | Google Workspace integration service account and SecOps feeds. | <code>iam-service-account</code> · <code>secops-feeds</code> | <code>google_service_account_key</code> |

## Variables

| name | description | type | required | default | producer |
|---|---|:---:|:---:|:---:|:---:|
| [project_id](variables.tf#L686) | Existing Google Cloud project ID linked to the Google SecOps instance (output from Stage 0). | <code>string</code> | ✓ |  |  |
| [secops_instance_config](variables.tf#L919) | Google SecOps tenant configuration (customer_id and region obtained after Step 2 onboarding). | <code title="object&#40;&#123;&#10;  customer_id &#61; string&#10;  region      &#61; string&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> | ✓ |  |  |
| [_tests](variables.tf#L19) | Dummy variable populated by tests pipeline. | <code>bool</code> |  | <code>false</code> |  |
| [audit_logs_config](variables.tf#L25) | Cloud Audit Logs Data Access configuration for chronicle.googleapis.com on the SecOps project. | <code title="object&#40;&#123;&#10;  enabled          &#61; optional&#40;bool, true&#41;&#10;  admin_read       &#61; optional&#40;bool, true&#41;&#10;  data_read        &#61; optional&#40;bool, true&#41;&#10;  data_write       &#61; optional&#40;bool, true&#41;&#10;  exempted_members &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [automation_config](variables.tf#L38) | Optional Day-2 CI/CD automation service accounts and Workload Identity Federation (WIF) configuration for SecOps Toolkit pipelines. | <code title="object&#40;&#123;&#10;  enabled &#61; optional&#40;bool, false&#41;&#10;  pipelines &#61; optional&#40;map&#40;object&#40;&#123;&#10;    enabled          &#61; optional&#40;bool, true&#41;&#10;    name             &#61; optional&#40;string&#41;&#10;    display_name     &#61; optional&#40;string&#41;&#10;    description      &#61; optional&#40;string&#41;&#10;    roles            &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    wif_principals   &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    wif_repositories &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;&#41;, &#123;&#10;    detection_as_code &#61; &#123;&#10;      enabled      &#61; true&#10;      name         &#61; &#34;secops-dac&#34;&#10;      display_name &#61; &#34;SecOps Detection-as-Code&#34;&#10;      description  &#61; &#34;CI&#47;CD service account for Detection-as-Code pipeline.&#34;&#10;      roles        &#61; &#91;&#34;SecOpsDetectionAsCode&#34;, &#34;roles&#47;chronicle.globalDataAccess&#34;&#93;&#10;    &#125;&#10;    parsers_as_code &#61; &#123;&#10;      enabled      &#61; true&#10;      name         &#61; &#34;secops-pac&#34;&#10;      display_name &#61; &#34;SecOps Parsers-as-Code&#34;&#10;      description  &#61; &#34;CI&#47;CD service account for Parsers-as-Code pipeline.&#34;&#10;      roles        &#61; &#91;&#34;SecOpsOnboardingEngineer&#34;&#93;&#10;    &#125;&#10;    response_as_code &#61; &#123;&#10;      enabled      &#61; true&#10;      name         &#61; &#34;secops-rac&#34;&#10;      display_name &#61; &#34;SecOps Response-as-Code&#34;&#10;      description  &#61; &#34;CI&#47;CD service account for Response-as-Code pipeline.&#34;&#10;      roles        &#61; &#91;&#34;SecOpsResponseAsCode&#34;&#93;&#10;    &#125;&#10;    dashboards_as_code &#61; &#123;&#10;      enabled      &#61; true&#10;      name         &#61; &#34;secops-dashboards&#34;&#10;      display_name &#61; &#34;SecOps Dashboards-as-Code&#34;&#10;      description  &#61; &#34;CI&#47;CD service account for Dashboards-as-Code pipeline.&#34;&#10;      roles        &#61; &#91;&#34;SecOpsDetectionEngineer&#34;&#93;&#10;    &#125;&#10;  &#125;&#41;&#10;  wif_config &#61; optional&#40;object&#40;&#123;&#10;    enabled               &#61; optional&#40;bool, false&#41;&#10;    pool_id               &#61; optional&#40;string, &#34;secops-cicd&#34;&#41;&#10;    pool_display_name     &#61; optional&#40;string, &#34;SecOps CI&#47;CD Pool&#34;&#41;&#10;    pool_description      &#61; optional&#40;string, &#34;Workload Identity Pool for SecOps Toolkit Day-2 pipelines.&#34;&#41;&#10;    provider_id           &#61; optional&#40;string, &#34;github&#34;&#41;&#10;    provider_display_name &#61; optional&#40;string, &#34;GitHub Actions&#34;&#41;&#10;    provider_description  &#61; optional&#40;string, &#34;OIDC Workload Identity Provider for SecOps Toolkit pipelines.&#34;&#41;&#10;    provider_template     &#61; optional&#40;string, &#34;github&#34;&#41;&#10;    issuer_uri            &#61; optional&#40;string&#41;&#10;    allowed_audiences     &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    attribute_condition   &#61; optional&#40;string&#41;&#10;    attribute_mapping     &#61; optional&#40;map&#40;string&#41;, &#123;&#125;&#41;&#10;    existing_pool_name    &#61; optional&#40;string&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [factories_config](variables.tf#L110) | Paths to YAML factory files and definitions for SecOps rules, reference lists, and data tables. Leave paths null to skip deploying starter content. | <code title="object&#40;&#123;&#10;  rules                &#61; optional&#40;string&#41;&#10;  rules_defs           &#61; optional&#40;string&#41;&#10;  reference_lists      &#61; optional&#40;string&#41;&#10;  reference_lists_defs &#61; optional&#40;string&#41;&#10;  data_tables          &#61; optional&#40;string&#41;&#10;  data_tables_defs     &#61; optional&#40;string&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [gcs_ingestion_bucket_config](variables.tf#L124) | Optional Cloud Storage staging bucket for batch and third-party log ingestion feeds, with optional per-stage CMEK encryption. | <code title="object&#40;&#123;&#10;  enabled            &#61; optional&#40;bool, false&#41;&#10;  name               &#61; optional&#40;string&#41;&#10;  location           &#61; optional&#40;string&#41;&#10;  storage_class      &#61; optional&#40;string, &#34;STANDARD&#34;&#41;&#10;  lifecycle_age_days &#61; optional&#40;number, 30&#41;&#10;  force_destroy      &#61; optional&#40;bool, false&#41;&#10;  versioning         &#61; optional&#40;bool, false&#41;&#10;  kms_key_id         &#61; optional&#40;string&#41;&#10;  labels             &#61; optional&#40;map&#40;string&#41;, &#123;&#125;&#41;&#10;  readers            &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;  writers            &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [iam](variables.tf#L143) | IAM configuration in {PRINCIPAL => {roles => [ROLES], scopes => [SCOPES]}} format. Supports predefined roles, custom role names from data/custom_roles, and optional Data RBAC scopes. | <code title="map&#40;object&#40;&#123;&#10;  roles  &#61; list&#40;string&#41;&#10;  scopes &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;&#125;&#41;&#41;">map&#40;object&#40;&#123;&#8230;&#125;&#41;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [ingestion_api_config](variables.tf#L174) | Dedicated Google SecOps Ingestion API service accounts bound to the SecOpsIngestionAPI custom role, with optional Secret Manager JSON key storage. | <code title="object&#40;&#123;&#10;  enabled &#61; optional&#40;bool, true&#41;&#10;  service_accounts &#61; optional&#40;map&#40;object&#40;&#123;&#10;    name                     &#61; optional&#40;string&#41;&#10;    display_name             &#61; optional&#40;string&#41;&#10;    description              &#61; optional&#40;string, &#34;Google SecOps Ingestion API service account.&#34;&#41;&#10;    create_key               &#61; optional&#40;bool, false&#41;&#10;    kms_key_id               &#61; optional&#40;string&#41;&#10;    secret_accessors         &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    token_creator_principals &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    wif_principals           &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;&#41;, &#123;&#10;    default &#61; &#123;&#10;      name         &#61; &#34;secops-ingestion-api&#34;&#10;      display_name &#61; &#34;SecOps Ingestion API&#34;&#10;    &#125;&#10;  &#125;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [monitoring_config](variables.tf#L198) | Cloud Monitoring dashboard, notification channels, and alerting configuration delegated to blueprints/secops-monitoring. Enabled by default in silent mode (dashboard active, alerts disabled until channels are configured). | <code title="object&#40;&#123;&#10;  enabled                      &#61; optional&#40;bool, true&#41;&#10;  deploy_dashboard             &#61; optional&#40;bool, true&#41;&#10;  deploy_platform_dashboard    &#61; optional&#40;bool, true&#41;&#10;  default_auto_close           &#61; optional&#40;string, &#34;604800s&#34;&#41;&#10;  default_notification_prompts &#61; optional&#40;list&#40;string&#41;, &#91;&#34;OPENED&#34;, &#34;CLOSED&#34;&#93;&#41;&#10;  notifications_enabled        &#61; optional&#40;bool&#41;&#10;  notification_emails          &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;  notification_channels &#61; optional&#40;list&#40;object&#40;&#123;&#10;    display_name &#61; string&#10;    type         &#61; string&#10;    labels       &#61; optional&#40;map&#40;string&#41;, &#123;&#125;&#41;&#10;    enabled      &#61; optional&#40;bool, true&#41;&#10;    sensitive_labels &#61; optional&#40;object&#40;&#123;&#10;      auth_token  &#61; optional&#40;string&#41;&#10;      password    &#61; optional&#40;string&#41;&#10;      service_key &#61; optional&#40;string&#41;&#10;    &#125;&#41;&#41;&#10;  &#125;&#41;&#41;, &#91;&#93;&#41;&#10;  notification_channels_by_key &#61; optional&#40;map&#40;object&#40;&#123;&#10;    display_name &#61; string&#10;    type         &#61; string&#10;    labels       &#61; optional&#40;map&#40;string&#41;, &#123;&#125;&#41;&#10;    enabled      &#61; optional&#40;bool, true&#41;&#10;    sensitive_labels &#61; optional&#40;object&#40;&#123;&#10;      auth_token  &#61; optional&#40;string&#41;&#10;      password    &#61; optional&#40;string&#41;&#10;      service_key &#61; optional&#40;string&#41;&#10;    &#125;&#41;&#41;&#10;  &#125;&#41;&#41;, &#123;&#125;&#41;&#10;  existing_notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;  channel_routing &#61; optional&#40;object&#40;&#123;&#10;    by_domain   &#61; optional&#40;map&#40;list&#40;string&#41;&#41;, &#123;&#125;&#41;&#10;    by_priority &#61; optional&#40;map&#40;list&#40;string&#41;&#41;, &#123;&#125;&#41;&#10;    by_severity &#61; optional&#40;map&#40;list&#40;string&#41;&#41;, &#123;&#125;&#41;&#10;    default     &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;  alerting_config &#61; optional&#40;object&#40;&#123;&#10;    secops_ingestion &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 80&#41;&#10;      duration              &#61; optional&#40;string, &#34;600s&#34;&#41;&#10;      quota_type            &#61; optional&#40;string&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;high&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    ingestion_quota_rejection &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      duration              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      quota_types           &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;CRITICAL&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;high&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    secops_ingestion_quota &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      yearly_quota_tb       &#61; optional&#40;number, 1&#41;&#10;      quota_unit            &#61; optional&#40;string, &#34;TiB&#34;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;high&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    forwarder_buffer_usage &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 80&#41;&#10;      input_types           &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      buffer_types          &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    secops_forwarder_silence &#61; optional&#40;object&#40;&#123;&#10;      enabled                       &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled         &#61; optional&#40;bool&#41;&#10;      duration                      &#61; optional&#40;string, &#34;3600s&#34;&#41;&#10;      alignment_period              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      exclude_special_collector_ids &#61; optional&#40;bool, true&#41;&#10;      excluded_collector_ids        &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      included_collector_ids        &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity                      &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority                      &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels         &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    forwarder_log_type_silence &#61; optional&#40;object&#40;&#123;&#10;      enabled                       &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled         &#61; optional&#40;bool&#41;&#10;      duration                      &#61; optional&#40;string, &#34;3600s&#34;&#41;&#10;      alignment_period              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      exclude_special_collector_ids &#61; optional&#40;bool, true&#41;&#10;      excluded_collector_ids        &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      excluded_log_types            &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      included_log_types            &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity                      &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority                      &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels         &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    secops_normalized_events_drop &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 50&#41;&#10;      duration              &#61; optional&#40;string, &#34;3600s&#34;&#41;&#10;      evaluation_interval   &#61; optional&#40;string, &#34;900s&#34;&#41;&#10;      min_raw_logs          &#61; optional&#40;number, 100&#41;&#10;      excluded_log_types    &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    high_latency &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 2&#41;&#10;      duration              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      group_by_method       &#61; optional&#40;bool, true&#41;&#10;      excluded_methods      &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    high_error_rate &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 0.1&#41;&#10;      duration              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      group_by_method       &#61; optional&#40;bool, true&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    auth_failure &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 0.1&#41;&#10;      duration              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      alignment_period      &#61; optional&#40;string, &#34;60s&#34;&#41;&#10;      group_by_method       &#61; optional&#40;bool, true&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    cmek_instance_unhealthy &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      duration              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      severity              &#61; optional&#40;string, &#34;CRITICAL&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;high&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    outofband_feed_unhealthy &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      duration              &#61; optional&#40;string, &#34;1800s&#34;&#41;&#10;      states                &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      excluded_feed_names   &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      excluded_log_types    &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    https_push_feed_unhealthy &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      duration              &#61; optional&#40;string, &#34;1800s&#34;&#41;&#10;      states                &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      excluded_feed_names   &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      excluded_log_types    &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    azure_event_hub_unhealthy &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      duration              &#61; optional&#40;string, &#34;1800s&#34;&#41;&#10;      states                &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      excluded_feed_names   &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    native_gcp_ingestion_unhealthy &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      duration              &#61; optional&#40;string, &#34;1800s&#34;&#41;&#10;      states                &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      excluded_log_types    &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    native_workspace_unhealthy &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      duration              &#61; optional&#40;string, &#34;1800s&#34;&#41;&#10;      states                &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      excluded_log_types    &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    ingestion_source_unhealthy &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      duration              &#61; optional&#40;string, &#34;1800s&#34;&#41;&#10;      states                &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      excluded_log_types    &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    outofband_backlog_growing &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      file_count_threshold  &#61; optional&#40;number, 0&#41;&#10;      duration              &#61; optional&#40;string, &#34;3600s&#34;&#41;&#10;      excluded_feed_names   &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    normalizer_unhealthy &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      duration              &#61; optional&#40;string, &#34;1800s&#34;&#41;&#10;      states                &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      excluded_log_types    &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    parser_failure_rate &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 5&#41;&#10;      min_logs              &#61; optional&#40;number, 100&#41;&#10;      duration              &#61; optional&#40;string, &#34;1800s&#34;&#41;&#10;      evaluation_interval   &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      excluded_log_types    &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    event_validation_failure_rate &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 5&#41;&#10;      min_events            &#61; optional&#40;number, 100&#41;&#10;      duration              &#61; optional&#40;string, &#34;1800s&#34;&#41;&#10;      evaluation_interval   &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      excluded_log_types    &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    agent_exporter_refused &#61; optional&#40;object&#40;&#123;&#10;      enabled                &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled  &#61; optional&#40;bool&#41;&#10;      duration               &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      excluded_collector_ids &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity               &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority               &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels  &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    agent_exporter_queue_high &#61; optional&#40;object&#40;&#123;&#10;      enabled                &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled  &#61; optional&#40;bool&#41;&#10;      threshold              &#61; optional&#40;number, 80&#41;&#10;      duration               &#61; optional&#40;string, &#34;900s&#34;&#41;&#10;      excluded_collector_ids &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity               &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority               &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels  &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    agent_silence &#61; optional&#40;object&#40;&#123;&#10;      enabled                &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled  &#61; optional&#40;bool&#41;&#10;      duration               &#61; optional&#40;string, &#34;3600s&#34;&#41;&#10;      alignment_period       &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      excluded_collector_ids &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      included_collector_ids &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity               &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority               &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels  &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    pipeline_high_latency &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold_ms          &#61; optional&#40;number, 5000&#41;&#10;      duration              &#61; optional&#40;string, &#34;600s&#34;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    pipeline_drop_rate &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 90&#41;&#10;      min_logs              &#61; optional&#40;number, 100&#41;&#10;      duration              &#61; optional&#40;string, &#34;1800s&#34;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    forwarder_log_drops &#61; optional&#40;object&#40;&#123;&#10;      enabled                &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled  &#61; optional&#40;bool&#41;&#10;      duration               &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      excluded_reasons       &#61; optional&#40;list&#40;string&#41;, &#91;&#34;regex&#34;&#93;&#41;&#10;      excluded_collector_ids &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity               &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority               &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels  &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    forwarder_heartbeat_stale &#61; optional&#40;object&#40;&#123;&#10;      enabled                &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled  &#61; optional&#40;bool&#41;&#10;      max_age_seconds        &#61; optional&#40;number, 1800&#41;&#10;      duration               &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      excluded_collector_ids &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity               &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority               &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels  &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    forwarder_resource_high &#61; optional&#40;object&#40;&#123;&#10;      enabled                &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled  &#61; optional&#40;bool&#41;&#10;      cpu_threshold          &#61; optional&#40;number, 85&#41;&#10;      memory_threshold       &#61; optional&#40;number, 85&#41;&#10;      disk_threshold         &#61; optional&#40;number, 85&#41;&#10;      duration               &#61; optional&#40;string, &#34;900s&#34;&#41;&#10;      excluded_collector_ids &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      severity               &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority               &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels  &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    api_quota_exceeded &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      duration              &#61; optional&#40;string, &#34;60s&#34;&#41;&#10;      severity              &#61; optional&#40;string, &#34;ERROR&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;high&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    api_429_rate &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 1&#41;&#10;      duration              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      group_by_method       &#61; optional&#40;bool, true&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    ha_cluster_silence &#61; optional&#40;map&#40;object&#40;&#123;&#10;      ingestion_sources     &#61; list&#40;string&#41;&#10;      duration              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      alignment_period      &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      severity              &#61; optional&#40;string, &#34;CRITICAL&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;high&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;&#41;, &#123;&#125;&#41;&#10;    silent_hosts &#61; optional&#40;map&#40;object&#40;&#123;&#10;      ingestion_sources     &#61; list&#40;string&#41;&#10;      duration              &#61; optional&#40;string, &#34;3600s&#34;&#41;&#10;      alignment_period      &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;low&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;&#41;, &#123;&#125;&#41;&#10;    rule_execution_state &#61; optional&#40;object&#40;&#123;&#10;      enabled                       &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled         &#61; optional&#40;bool&#41;&#10;      limited_notifications_enabled &#61; optional&#40;bool&#41;&#10;      paused_notifications_enabled  &#61; optional&#40;bool&#41;&#10;      mode                          &#61; optional&#40;string, &#34;log_alert&#34;&#41;&#10;      notification_rate_limit       &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      metric_threshold              &#61; optional&#40;number, 0&#41;&#10;      metric_alignment_period       &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      limited_severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      paused_severity               &#61; optional&#40;string, &#34;CRITICAL&#34;&#41;&#10;      limited_priority              &#61; optional&#40;string, &#34;high&#34;&#41;&#10;      paused_priority               &#61; optional&#40;string, &#34;high&#34;&#41;&#10;      limited_channels              &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      paused_channels               &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      notification_channels         &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    rule_deleted_or_disabled &#61; optional&#40;object&#40;&#123;&#10;      enabled                 &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled   &#61; optional&#40;bool&#41;&#10;      exempted_principals     &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      notification_rate_limit &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      severity                &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority                &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels   &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    feed_or_parser_deleted &#61; optional&#40;object&#40;&#123;&#10;      enabled                 &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled   &#61; optional&#40;bool&#41;&#10;      exempted_principals     &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      notification_rate_limit &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      severity                &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority                &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels   &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    datarbac_scope_changed &#61; optional&#40;object&#40;&#123;&#10;      enabled                 &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled   &#61; optional&#40;bool&#41;&#10;      exempted_principals     &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      notification_rate_limit &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      severity                &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority                &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels   &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    project_iam_policy_changed &#61; optional&#40;object&#40;&#123;&#10;      enabled                 &#61; optional&#40;bool, true&#41;&#10;      notifications_enabled   &#61; optional&#40;bool&#41;&#10;      exempted_principals     &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      notification_rate_limit &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      severity                &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority                &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels   &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    kms_key_disabled_or_destroyed &#61; optional&#40;object&#40;&#123;&#10;      enabled                 &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled   &#61; optional&#40;bool&#41;&#10;      notification_rate_limit &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      severity                &#61; optional&#40;string, &#34;CRITICAL&#34;&#41;&#10;      priority                &#61; optional&#40;string, &#34;high&#34;&#41;&#10;      notification_channels   &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    vpc_sc_or_permission_denied &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 10&#41;&#10;      alignment_period      &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      duration              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    feed_activity_errors &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 5&#41;&#10;      alignment_period      &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      duration              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      include_sts           &#61; optional&#40;bool, true&#41;&#10;      bucket_name           &#61; optional&#40;string&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    soar_errors &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 10&#41;&#10;      alignment_period      &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      duration              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      containers            &#61; optional&#40;list&#40;string&#41;, &#91;&#34;playbook&#34;, &#34;python&#34;&#93;&#41;&#10;      severity              &#61; optional&#40;string, &#34;WARNING&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;medium&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;    soar_etl_errors &#61; optional&#40;object&#40;&#123;&#10;      enabled               &#61; optional&#40;bool, false&#41;&#10;      notifications_enabled &#61; optional&#40;bool&#41;&#10;      threshold             &#61; optional&#40;number, 5&#41;&#10;      alignment_period      &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      duration              &#61; optional&#40;string, &#34;300s&#34;&#41;&#10;      severity              &#61; optional&#40;string, &#34;ERROR&#34;&#41;&#10;      priority              &#61; optional&#40;string, &#34;high&#34;&#41;&#10;      notification_channels &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    &#125;&#41;, &#123;&#125;&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [regions](variables.tf#L691) | Region definitions used for Secret Manager regional secret storage and optional GCS staging bucket. | <code title="object&#40;&#123;&#10;  primary   &#61; string&#10;  secondary &#61; string&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code title="&#123;&#10;  primary   &#61; &#34;europe-west1&#34;&#10;  secondary &#61; &#34;europe-west4&#34;&#10;&#125;">&#123;&#8230;&#125;</code> |  |
| [secops_bigquery_export](variables.tf#L703) | Optional Google SecOps BigQuery export settings for UDM events, detections, IoC matches, and entity graph data. | <code title="object&#40;&#123;&#10;  enabled                  &#61; optional&#40;bool, true&#41;&#10;  big_query_export_package &#61; optional&#40;string&#41;&#10;  entity_graph_settings &#61; optional&#40;object&#40;&#123;&#10;    enabled        &#61; bool&#10;    retention_days &#61; number&#10;  &#125;&#41;&#41;&#10;  ioc_matches_settings &#61; optional&#40;object&#40;&#123;&#10;    enabled        &#61; bool&#10;    retention_days &#61; number&#10;  &#125;&#41;&#41;&#10;  rule_detections_settings &#61; optional&#40;object&#40;&#123;&#10;    enabled        &#61; bool&#10;    retention_days &#61; number&#10;  &#125;&#41;&#41;&#10;  udm_events_aggregates_settings &#61; optional&#40;object&#40;&#123;&#10;    enabled        &#61; bool&#10;    retention_days &#61; number&#10;  &#125;&#41;&#41;&#10;  udm_events_settings &#61; optional&#40;object&#40;&#123;&#10;    enabled        &#61; bool&#10;    retention_days &#61; number&#10;  &#125;&#41;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>null</code> |  |
| [secops_case_close_definitions](variables.tf#L744) | Map of SecOps SOAR case close definitions to provision. | <code title="map&#40;object&#40;&#123;&#10;  close_reason &#61; string&#10;  root_cause   &#61; string&#10;&#125;&#41;&#41;">map&#40;object&#40;&#123;&#8230;&#125;&#41;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [secops_case_stages](variables.tf#L766) | Map of SecOps SOAR case stage definitions to provision. | <code title="map&#40;object&#40;&#123;&#10;  display_name &#61; string&#10;  order        &#61; number&#10;&#125;&#41;&#41;">map&#40;object&#40;&#123;&#8230;&#125;&#41;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [secops_case_tags](variables.tf#L776) | Map of SecOps SOAR case tag definitions to provision. | <code title="map&#40;object&#40;&#123;&#10;  display_name      &#61; string&#10;  can_be_case_title &#61; optional&#40;bool, false&#41;&#10;  comparison_type   &#61; string&#10;  match_criteria    &#61; string&#10;  priority          &#61; number&#10;  value             &#61; string&#10;  property_name     &#61; optional&#40;string&#41;&#10;&#125;&#41;&#41;">map&#40;object&#40;&#123;&#8230;&#125;&#41;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [secops_custom_lists](variables.tf#L817) | Optional map of SecOps SOAR custom list entries (blocklists, allowlists, or playbook reference entries). | <code title="map&#40;object&#40;&#123;&#10;  category          &#61; string&#10;  entity_identifier &#61; string&#10;  environments      &#61; optional&#40;list&#40;string&#41;, &#91;&#34;Default Environment&#34;&#93;&#41;&#10;&#125;&#41;&#41;">map&#40;object&#40;&#123;&#8230;&#125;&#41;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [secops_custom_logtypes](variables.tf#L828) | Map of custom SIEM LogType IDs to their configurations. Custom log types are create-only and cannot be updated or deleted after creation. | <code title="map&#40;object&#40;&#123;&#10;  log_type_label    &#61; string&#10;  display_name      &#61; string&#10;  product_source    &#61; string&#10;  is_custom         &#61; optional&#40;bool, true&#41;&#10;  has_custom_parser &#61; optional&#40;bool, true&#41;&#10;&#125;&#41;&#41;">map&#40;object&#40;&#123;&#8230;&#125;&#41;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [secops_data_rbac_config](variables.tf#L855) | SecOps Data RBAC labels and scopes configuration. | <code title="object&#40;&#123;&#10;  labels &#61; optional&#40;map&#40;object&#40;&#123;&#10;    description &#61; string&#10;    label_id    &#61; string&#10;    udm_query   &#61; string&#10;  &#125;&#41;&#41;, &#123;&#125;&#41;&#10;  scopes &#61; optional&#40;map&#40;object&#40;&#123;&#10;    description &#61; string&#10;    scope_id    &#61; string&#10;    allowed_data_access_labels &#61; optional&#40;list&#40;object&#40;&#123;&#10;      data_access_label &#61; optional&#40;string&#41;&#10;      log_type          &#61; optional&#40;string&#41;&#10;      asset_namespace   &#61; optional&#40;string&#41;&#10;      ingestion_label &#61; optional&#40;object&#40;&#123;&#10;        ingestion_label_key   &#61; string&#10;        ingestion_label_value &#61; optional&#40;string&#41;&#10;      &#125;&#41;&#41;&#10;    &#125;&#41;&#41;, &#91;&#93;&#41;&#10;    denied_data_access_labels &#61; optional&#40;list&#40;object&#40;&#123;&#10;      data_access_label &#61; optional&#40;string&#41;&#10;      log_type          &#61; optional&#40;string&#41;&#10;      asset_namespace   &#61; optional&#40;string&#41;&#10;      ingestion_label &#61; optional&#40;object&#40;&#123;&#10;        ingestion_label_key   &#61; string&#10;        ingestion_label_value &#61; optional&#40;string&#41;&#10;      &#125;&#41;&#41;&#10;    &#125;&#41;&#41;, &#91;&#93;&#41;&#10;  &#125;&#41;&#41;, &#123;&#125;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [secops_envs](variables.tf#L890) | Map of SecOps SOAR environments to provision. Optional fields fall back to built-in defaults if omitted. | <code title="map&#40;object&#40;&#123;&#10;  display_name        &#61; string&#10;  description         &#61; optional&#40;string, &#34;&#34;&#41;&#10;  aliases             &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;  contact             &#61; optional&#40;string, &#34;&#34;&#41;&#10;  contact_email       &#61; optional&#40;string, &#34;&#34;&#41;&#10;  contact_phone       &#61; optional&#40;string, &#34;&#34;&#41;&#10;  retention_duration  &#61; optional&#40;number, 12&#41;&#10;  instance_uri        &#61; optional&#40;string, null&#41;&#10;  deletion_protection &#61; optional&#40;bool, false&#41;&#10;&#125;&#41;&#41;">map&#40;object&#40;&#123;&#8230;&#125;&#41;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [secops_group_principals](variables.tf#L907) | Cloud Identity group emails assigned to predefined SecOps admin, editor, viewer, and SOAR admin roles. | <code title="object&#40;&#123;&#10;  admins      &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;  editors     &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;  viewers     &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;  soar_admins &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [secops_soar_networks](variables.tf#L927) | Map of SecOps SOAR internal CIDR network ranges used to classify internal and external entities. | <code title="map&#40;object&#40;&#123;&#10;  display_name &#61; string&#10;  address      &#61; string&#10;  environments &#61; optional&#40;list&#40;string&#41;, &#91;&#34;Default Environment&#34;&#93;&#41;&#10;  priority     &#61; optional&#40;number, 100&#41;&#10;&#125;&#41;&#41;">map&#40;object&#40;&#123;&#8230;&#125;&#41;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [secops_watchlists](variables.tf#L939) | Optional map of Google SecOps manual entity watchlists with risk score multipliers. | <code title="map&#40;object&#40;&#123;&#10;  display_name       &#61; string&#10;  watchlist_id       &#61; optional&#40;string&#41;&#10;  description        &#61; optional&#40;string&#41;&#10;  multiplying_factor &#61; optional&#40;number, 1.0&#41;&#10;  pinned             &#61; optional&#40;bool, false&#41;&#10;&#125;&#41;&#41;">map&#40;object&#40;&#123;&#8230;&#125;&#41;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [secrets_config](variables.tf#L952) | Optional per-stage Secret Manager settings (such as optional CMEK encryption key for Stage 1 secrets). | <code title="object&#40;&#123;&#10;  kms_key_id &#61; optional&#40;string&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [soar_baseline_config](variables.tf#L961) | Opt-in starter SOAR taxonomy (case stages, close definitions, case tags, and RFC 1918 internal networks) merged with explicit user maps. | <code title="object&#40;&#123;&#10;  enabled                        &#61; optional&#40;bool, false&#41;&#10;  include_case_stages            &#61; optional&#40;bool, true&#41;&#10;  include_case_close_definitions &#61; optional&#40;bool, true&#41;&#10;  include_case_tags              &#61; optional&#40;bool, true&#41;&#10;  include_rfc1918_networks       &#61; optional&#40;bool, true&#41;&#10;  default_environments           &#61; optional&#40;list&#40;string&#41;, &#91;&#34;Default Environment&#34;&#93;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [third_party_integration_config](variables.tf#L975) | SecOps Feeds configuration for Microsoft Entra ID (Azure AD), Okta, and Google Workspace logs and context ingestion. Prefer secret_manager_config over inline credentials. | <code title="object&#40;&#123;&#10;  azure_ad &#61; optional&#40;object&#40;&#123;&#10;    secret_manager_config &#61; optional&#40;object&#40;&#123;&#10;      region      &#61; string&#10;      secret_name &#61; string&#10;      version     &#61; optional&#40;string&#41;&#10;    &#125;&#41;&#41;&#10;    oauth_credentials &#61; object&#40;&#123;&#10;      client_id     &#61; string&#10;      client_secret &#61; optional&#40;string&#41;&#10;    &#125;&#41;&#10;    retrieve_devices &#61; optional&#40;bool, true&#41;&#10;    retrieve_groups  &#61; optional&#40;bool, true&#41;&#10;    tenant_id        &#61; string&#10;  &#125;&#41;&#41;&#10;  okta &#61; optional&#40;object&#40;&#123;&#10;    api_key                    &#61; optional&#40;string&#41;&#10;    hostname                   &#61; string&#10;    manager_id_reference_field &#61; string&#10;    secret_manager_config &#61; optional&#40;object&#40;&#123;&#10;      region      &#61; string&#10;      secret_name &#61; string&#10;      version     &#61; optional&#40;string&#41;&#10;    &#125;&#41;&#41;&#10;  &#125;&#41;&#41;&#10;  workspace &#61; optional&#40;object&#40;&#123;&#10;    customer_id    &#61; string&#10;    delegated_user &#61; string&#10;    applications &#61; optional&#40;list&#40;string&#41;, &#91;&#10;      &#34;access_transparency&#34;, &#34;admin&#34;, &#34;calendar&#34;, &#34;chat&#34;, &#34;drive&#34;, &#34;gcp&#34;,&#10;      &#34;gplus&#34;, &#34;groups&#34;, &#34;groups_enterprise&#34;, &#34;jamboard&#34;, &#34;login&#34;, &#34;meet&#34;,&#10;      &#34;mobile&#34;, &#34;rules&#34;, &#34;saml&#34;, &#34;token&#34;, &#34;user_accounts&#34;,&#10;      &#34;context_aware_access&#34;, &#34;chrome&#34;, &#34;data_studio&#34;, &#34;keep&#34;,&#10;    &#93;&#41;&#10;  &#125;&#41;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [webhook_feeds_config](variables.tf#L1035) | SecOps HTTPS push webhook feeds configuration. | <code title="map&#40;object&#40;&#123;&#10;  display_name    &#61; optional&#40;string&#41;&#10;  log_type        &#61; string&#10;  split_delimiter &#61; optional&#40;string&#41;&#10;&#125;&#41;&#41;">map&#40;object&#40;&#123;&#8230;&#125;&#41;&#41;</code> |  | <code>&#123;&#125;</code> |  |

## Outputs

| name | description | sensitive | consumers |
|---|---|:---:|---|
| [automation_service_accounts](outputs.tf#L17) | Map of optional Day-2 CI/CD automation service account emails. |  |  |
| [bigquery_export_id](outputs.tf#L22) | Google SecOps BigQuery export resource ID, if enabled. |  |  |
| [case_tags](outputs.tf#L27) | Map of provisioned SecOps SOAR case tag definition resource names. |  |  |
| [custom_lists](outputs.tf#L32) | Map of provisioned SecOps SOAR custom list resource names. |  |  |
| [custom_roles](outputs.tf#L37) | Map of SecOps custom role names to full GCP custom role IDs. |  |  |
| [environments](outputs.tf#L42) | Map of provisioned SecOps SOAR environment resource names. |  |  |
| [gcs_ingestion_bucket](outputs.tf#L47) | Optional Cloud Storage ingestion staging bucket name. |  |  |
| [ingestion_api_secret_ids](outputs.tf#L52) | Map of Secret Manager secret IDs for Ingestion API service accounts with create_key enabled. |  |  |
| [ingestion_api_service_accounts](outputs.tf#L60) | Map of Google SecOps Ingestion API service account emails. |  |  |
| [monitoring_dashboard_id](outputs.tf#L65) | Cloud Monitoring SecOps ingestion dashboard resource ID, if monitoring is enabled. |  |  |
| [monitoring_dashboard_ids](outputs.tf#L70) | Map of deployed Cloud Monitoring SecOps dashboard resource IDs, if monitoring is enabled. |  |  |
| [monitoring_platform_dashboard_id](outputs.tf#L75) | Cloud Monitoring SecOps API, rules, and platform dashboard resource ID, if monitoring is enabled. |  |  |
| [project_id](outputs.tf#L80) | SecOps project ID. |  |  |
| [soar_networks](outputs.tf#L85) | Map of provisioned SecOps SOAR network resource names. |  |  |
| [watchlists](outputs.tf#L90) | Map of provisioned Google SecOps watchlist resource names. |  |  |
| [webhook_feeds](outputs.tf#L95) | Map of provisioned webhook feed IDs. |  |  |
| [workload_identity_pool_id](outputs.tf#L100) | Workload Identity Pool resource name for Day-2 automation pipelines, if configured. |  |  |
| [workload_identity_provider_id](outputs.tf#L105) | Workload Identity Provider resource name for Day-2 automation pipelines, if created by Stage 1. |  |  |
| [workspace_service_account_client_id](outputs.tf#L113) | OAuth2 client ID (unique_id) of the Workspace integration service account for Domain-Wide Delegation setup. |  |  |
<!-- END TFDOC -->
