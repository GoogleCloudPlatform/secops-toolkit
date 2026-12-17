# SecOps Toolkit Foundation — Stage 0: Project bootstrap setup

Prepare a Google Cloud project for Google Security Operations (Google SecOps) onboarding inside a new or existing Google Cloud organization.

Stage 0 supports four deployment topologies:

- **Dedicated SecOps folder under the organization**: Creates a `SecOps` folder directly under the organization and places the new project inside it.
- **Dedicated SecOps folder under an existing FAST folder**: Creates a `SecOps` folder under an existing parent folder (for example, a FAST Security folder) by setting `folder_parent`.
- **Direct placement under an organization or folder**: Creates a new project under an explicit `parent` folder or directly under `organizations/<organization_id>`.
- **Existing project reuse**: Enables required APIs, Essential Contacts, onboarding IAM roles, CMEK, and VPC Service Controls on a project that already exists.

Stage 0 uses version-pinned [Cloud Foundation Fabric](https://github.com/GoogleCloudPlatform/cloud-foundation-fabric) modules (`v60.0.0`).

![Google SecOps Stage 0 Hierarchy and VPC-SC Architecture](images/hierarchy_diagram.png)

<!-- BEGIN TOC -->
- [Prerequisites](#prerequisites)
- [Required IAM roles (least privilege)](#required-iam-roles-least-privilege)
- [Quick start](#quick-start)
- [Deployment scenarios](#deployment-scenarios)
  - [Reuse an existing project](#reuse-an-existing-project)
  - [Place a new SecOps folder under an existing FAST folder](#place-a-new-secops-folder-under-an-existing-fast-folder)
  - [Organization policy override for legacy service account keys](#organization-policy-override-for-legacy-service-account-keys)
- [Customer-Managed Encryption Keys (CMEK)](#customer-managed-encryption-keys-cmek)
- [Customizing VPC Service Controls (VPC-SC)](#customizing-vpc-service-controls-vpc-sc)
  - [Dry-run to enforced workflow](#dry-run-to-enforced-workflow)
  - [Conditional ingress and egress policies](#conditional-ingress-and-egress-policies)
  - [Extending access levels and custom policies](#extending-access-levels-and-custom-policies)
- [Workforce Identity Federation (optional)](#workforce-identity-federation-optional)
  - [OIDC provider example (Microsoft Entra ID)](#oidc-provider-example-microsoft-entra-id)
  - [SAML 2.0 provider example (Okta)](#saml-20-provider-example-okta)
- [Step 2 handoff: manual SecOps onboarding](#step-2-handoff-manual-secops-onboarding)
- [Files](#files)
- [Variables](#variables)
- [Outputs](#outputs)
<!-- END TOC -->

## Prerequisites

1. **Terraform 1.12.2 or later** (or compatible OpenTofu version) with credentials authenticated to Google Cloud.
2. **A billing and quota project (`billing_project`)**: The Google Terraform providers set `user_project_override = true` and bill API quota to `billing_project`. This setting is required when managing Access Context Manager (VPC Service Controls) resources with Application Default Credentials.
3. **An existing Google Cloud organization (`organization_id`)** and, when creating a new project, a **Cloud Billing account ID** that matches the billing account used for your Google SecOps subscription order.
4. **Optional remote state bucket**: Copy [backend.tf.sample](backend.tf.sample) to `backend.tf` and point it to a GCS bucket before running `terraform init`.

## Required IAM roles (least privilege)

Grant the automation service account or operator running Stage 0 only the roles required for the features you enable:

| Scope | Role | When Required |
|---|---|---|
| Organization or parent folder | `roles/resourcemanager.folderCreator` | Creating a folder (`project_create_config.bootstrap_folder = true`) |
| Organization or parent folder | `roles/resourcemanager.projectCreator` | Creating a new project (`project_create_config != null`) |
| Billing account | `roles/billing.user` | Linking a new project to a billing account |
| SecOps project | `roles/serviceusage.serviceUsageAdmin` | Enabling Chronicle, Essential Contacts, and Cloud KMS APIs |
| SecOps project | `roles/essentialcontacts.admin` | Configuring `essential_contacts` |
| SecOps project | `roles/resourcemanager.projectIamAdmin` | Granting `onboarding_principals` or service agent bindings |
| SecOps project | `roles/cloudkms.admin` | Enabling CMEK (`cmek_config.enabled = true`) |
| SecOps project or organization | `roles/orgpolicy.policyAdmin` | Enabling `allow_service_account_key_creation = true` |
| Organization | `roles/accesscontextmanager.policyAdmin` | Enabling VPC Service Controls (`vpc_sc_config.enabled = true`) |
| Organization | `roles/iam.workforcePoolAdmin` | Enabling Workforce Identity Federation (`workforce_identity_config.enabled = true`) |

## Quick start

1. Copy the sample variables file (and optionally the remote backend sample):

   ```shell
   cp terraform.tfvars.sample terraform.tfvars
   # Optional: cp backend.tf.sample backend.tf
   ```

2. Edit `terraform.tfvars` with your organization ID, billing project, project ID, and desired options:

   ```hcl
   billing_project    = "example-billing-quota-project"
   project_id         = "example-prod-secops-0"
   organization_id    = "123456789012"
   essential_contacts = ["secops-alerts@example.com"]

   project_create_config = {
     billing_account  = "000000-000000-000000"
     bootstrap_folder = true
     folder_name      = "SecOps"
   }

   onboarding_principals = [
     "group:secops-onboarding@example.com",
   ]

   # Optional: enable Customer-Managed Encryption Keys (CMEK)
   cmek_config = {
     enabled         = false
     location        = "europe-west1"
     keyring_name    = "secops-keyring"
     key_name        = "secops-key"
     rotation_period = "7776000s"
   }

   # Optional: enable VPC Service Controls (starts in dry-run mode)
   vpc_sc_config = {
     enabled     = false
     enforce     = false
     scc_enabled = false
   }

   # Optional: enable organization-level Workforce Identity Federation
   # workforce_identity_config = {
   #   enabled = true
   #   pool_id = "secops-workforce-pool"
   #   providers = { ... }
   # }
   ```

3. Initialize, review the plan, and apply:

   ```shell
   terraform init
   terraform plan
   terraform apply
   ```

4. Capture the Stage 0 outputs for Step 2 onboarding and Stage 1:

   ```shell
   terraform output
   ```

## Deployment scenarios

### Reuse an existing project

Omit `project_create_config` (or set it to `null`) to keep an existing Google Cloud project and configure only APIs, Essential Contacts, onboarding IAM, CMEK, and VPC Service Controls:

```hcl
billing_project = "example-billing-quota-project"
project_id      = "example-existing-secops-0"
organization_id = "123456789012"
```

### Place a new SecOps folder under an existing FAST folder

Set both `bootstrap_folder = true` and `folder_parent` inside `project_create_config`:

```hcl
project_create_config = {
  billing_account  = "000000-000000-000000"
  bootstrap_folder = true
  folder_name      = "SecOps"
  folder_parent    = "folders/9876543210"
}
```

### Organization policy override for legacy service account keys

By default, Stage 0 does **not** relax `iam.disableServiceAccountKeyCreation`. If you plan to configure the Google Workspace feed in Stage 1 (which requires a service account key for Domain-Wide Delegation), opt in explicitly:

```hcl
allow_service_account_key_creation = true
```

## Customer-Managed Encryption Keys (CMEK)

Enable `cmek_config` to provision a Cloud KMS keyring and symmetric key for [CMEK in Google SecOps](https://cloud.google.com/chronicle/docs/secops/cmek_for_secops).

> [!IMPORTANT]
> CMEK can only be attached when provisioning a **new** Google SecOps instance during Step 2 onboarding. For multi-region SecOps instances, you must create the KMS key in the required colocated single region (`europe-west1` for `eu`, `us-central1` for `us`). Stage 0 validates that `cmek_config.location` is not a multi-region or `global` value.

When `cmek_config.grant_service_agent = true` (the default), Stage 0 automatically grants `roles/cloudkms.cryptoKeyEncrypterDecrypter` on the key to the project's Chronicle service agent (`service-<PROJECT_NUMBER>@gcp-sa-chronicle.iam.gserviceaccount.com`) and exports the full key resource ID as the `kms_key_id` output.

```hcl
cmek_config = {
  enabled          = true
  location         = "europe-west1"
  keyring_name     = "secops-keyring"
  key_name         = "secops-key"
  rotation_period  = "7776000s" # 90 days
  protection_level = "SOFTWARE" # Use "HSM" for Cloud HSM keys
}
```

## Customizing VPC Service Controls (VPC-SC)

Stage 0 manages VPC Service Controls through the Cloud Foundation Fabric [`vpc-sc` module](https://github.com/GoogleCloudPlatform/cloud-foundation-fabric/tree/v60.0.0/modules/vpc-sc) and YAML factories under `vpcsc/`.

### Dry-run to enforced workflow

1. Start with `vpc_sc_config.enabled = true` and `vpc_sc_config.enforce = false` (the default). Stage 0 writes the perimeter configuration into the dry-run `spec` only (`use_explicit_dry_run_spec = true`).
2. Monitor VPC-SC dry-run violations in Cloud Audit Logs (and the VPC Service Controls Violation Analyzer) for 1 to 2 weeks while validating SecOps UI access, ingestion pipelines, and SOAR integrations.
3. Add any required IP ranges, regions, or service accounts under `vpcsc/access-levels/`, `vpcsc/ingress-policies/`, or `vpcsc/egress-policies/`.
4. Set `vpc_sc_config.enforce = true` and run `terraform apply` to promote the verified rules into the enforced `status` block.

### Conditional ingress and egress policies

To avoid empty-identity policy errors and overly permissive rules, Stage 0 attaches built-in policies only when their matching feature is enabled:

| Policy File | Direction | Attached When | Scope |
|---|---|---|---|
| `vpcsc/ingress-policies/siem.yaml` | Ingress | Always (when VPC-SC enabled) | Allows `user:malachite-data-plane-api@prod.google.com` to access `storage.googleapis.com` |
| `vpcsc/ingress-policies/cmek.yaml` | Ingress | `cmek_config.enabled` or `vpc_sc_config.cmek_enabled` | Allows the project Chronicle service agent to access `cloudkms.googleapis.com` |
| `vpcsc/ingress-policies/scc.yaml` | Ingress | `vpc_sc_config.scc_enabled = true` | Allows org-level SecOps SOAR, SCC, CSC HPSA, and ASM HPSA service agents |
| `vpcsc/egress-policies/secops.yaml` | Egress | `vpc_sc_config.scc_enabled = true` | Allows org-level SOAR and SCC service agents from the SecOps project |
| `vpcsc/ingress-policies/soar.yaml` | Ingress | `vpc_sc_config.soar_service_accounts` is non-empty | Allows only the explicitly listed SOAR service accounts to access `secretmanager.googleapis.com` |

### Extending access levels and custom policies

Every `.yaml` file placed in `vpcsc/access-levels/` is discovered automatically and attached to the SecOps perimeter. Before applying, replace the example entries in `vpcsc/access-levels/ips.yaml` and `vpcsc/access-levels/geo.yaml` with your corporate values:

- **By IP range (`vpcsc/access-levels/ips.yaml`)**:

  ```yaml
  conditions:
    - ip_subnetworks:
        - 203.0.113.0/24
  ```

- **By country (`vpcsc/access-levels/geo.yaml`)**:

  ```yaml
  conditions:
    - regions:
        - IT
  ```

- **By user or service account (`vpcsc/access-levels/users.yaml`)**:

  ```yaml
  conditions:
    - members:
        - user:admin@example.com
        - serviceAccount:automation@example-prod-secops-0.iam.gserviceaccount.com
  ```

Any additional `.yaml` files you add to `vpcsc/ingress-policies/` or `vpcsc/egress-policies/` (outside the built-in filenames) are also attached to the perimeter automatically.

## Workforce Identity Federation (optional)

Google SecOps supports signing users in through **Cloud Identity / Google Workspace** or through a third-party identity provider (such as Microsoft Entra ID, Okta, or AD FS) by using [Workforce Identity Federation](https://cloud.google.com/chronicle/docs/onboard/configure-authentication).

`workforce_identity_config` is **optional and disabled by default** (`enabled = false`). Leave it disabled if your SOC uses Cloud Identity or reuses a Workforce Identity Pool already provisioned by your cloud platform team.

> [!IMPORTANT]
> Workforce Identity Pools are **organization-level** resources. The operator or automation service account running Stage 0 with `workforce_identity_config.enabled = true` must hold `roles/iam.workforcePoolAdmin` on `organizations/<organization_id>` (and `iam.googleapis.com` must be enabled on `billing_project`). To attach a provider to an existing pool without creating a new one, set `create_pool = false` and pass the existing `pool_id`.

For unified Google SecOps (SIEM and SOAR), map `google.subject`, `google.groups`, `google.display_name`, `attribute.first_name`, `attribute.last_name`, and `attribute.user_email` as documented in [Configure a third-party identity provider](https://cloud.google.com/chronicle/docs/onboard/configure-authentication).

### OIDC provider example (Microsoft Entra ID)

```hcl
workforce_identity_config = {
  enabled          = true
  pool_id          = "secops-workforce-pool"
  display_name     = "Google SecOps Workforce Pool"
  session_duration = "28800s" # 8 hours
  providers = {
    entra-id-oidc = {
      display_name = "Entra ID OIDC"
      attribute_mapping = {
        "google.subject"       = "assertion.sub"
        "google.groups"        = "assertion.groups"
        "google.display_name"  = "assertion.name"
        "attribute.first_name" = "assertion.given_name"
        "attribute.last_name"  = "assertion.family_name"
        "attribute.user_email" = "assertion.email"
      }
      oidc = {
        issuer_uri = "https://login.microsoftonline.com/<TENANT_ID>/v2.0"
        client_id  = "<APP_CLIENT_ID>"
        web_sso_config = {
          response_type             = "CODE"
          assertion_claims_behavior = "MERGE_USER_INFO_OVER_ID_TOKEN_CLAIMS"
          additional_scopes         = ["email", "profile"]
        }
      }
      # Optional: retrieve additional Entra ID groups when users exceed token limits
      # extra_attributes_oauth2_client = {
      #   attributes_type = "AZURE_AD_GROUPS_MAIL"
      #   issuer_uri      = "https://login.microsoftonline.com/<TENANT_ID>/v2.0"
      #   client_id       = "<EXTRA_ATTRS_CLIENT_ID>"
      #   filter          = "securityEnabled eq true"
      # }
    }
  }
}
```

Pass sensitive OIDC client secrets through `workforce_identity_secrets` via environment variables rather than committing them to `terraform.tfvars`:

```shell
export TF_VAR_workforce_identity_secrets='{"entra-id-oidc":{"oidc_client_secret":"<OIDC_CLIENT_SECRET>"}}'
```

### SAML 2.0 provider example (Okta)

```hcl
workforce_identity_config = {
  enabled          = true
  pool_id          = "secops-workforce-pool"
  display_name     = "Google SecOps Workforce Pool"
  session_duration = "28800s"
  providers = {
    okta-saml = {
      display_name = "Okta SAML"
      attribute_mapping = {
        "google.subject"       = "assertion.subject"
        "google.groups"        = "assertion.attributes.groups"
        "google.display_name"  = "assertion.attributes.display_name[0]"
        "attribute.first_name" = "assertion.attributes.first_name[0]"
        "attribute.last_name"  = "assertion.attributes.last_name[0]"
        "attribute.user_email" = "assertion.attributes.emailaddress[0]"
      }
      saml = {
        idp_metadata_xml_path = "./okta-idp-metadata.xml"
      }
    }
  }
}
```

## Step 2 handoff: manual SecOps onboarding

After `terraform apply` succeeds, complete [Google SecOps onboarding](https://cloud.google.com/chronicle/docs/onboard/link-chronicle-cloud) using the outputs from Stage 0:

| Stage 0 Output | Where to Use It |
|---|---|
| `project_id` | Select this project in the Google SecOps onboarding portal and pass it to Stage 1 (`project_id`) |
| `kms_key_id` | Paste into the CMEK configuration step during initial tenant creation (if CMEK is enabled) |
| `chronicle_service_agent` | Verify the service agent is listed with `roles/chronicle.serviceAgent` and `roles/cloudkms.cryptoKeyEncrypterDecrypter` |
| `workforce_pool_id` | Select this Workforce Identity Pool during Step 2 identity provider configuration (if Workforce Identity Federation is enabled) |
| `workforce_principal_set_prefix` | Use as the principal prefix when binding federated IdP groups in Stage 1 `var.iam` (`<prefix>/group/<group_id>`) |

Once onboarding finishes, copy your new tenant's **`customer_id`** (UUID) and **`region`** (for example, `europe` or `us`) from the Google SecOps **Settings > Profile** page and proceed to [Stage 1 (`1-secops`)](../1-secops/).

<!-- TFDOC OPTS files:1 show_extra:1 -->
<!-- BEGIN TFDOC -->
## Files

| name | description | modules | resources |
|---|---|---|---|
| [kms.tf](./kms.tf) | Customer-Managed Encryption Key (CMEK) resources. | <code>kms</code> |  |
| [main.tf](./main.tf) | Project, folder, APIs, and onboarding IAM. | <code>folder</code> · <code>project</code> |  |
| [outputs.tf](./outputs.tf) | Module outputs. |  |  |
| [providers.tf](./providers.tf) | Terraform providers. |  |  |
| [variables.tf](./variables.tf) | Module variables. |  |  |
| [versions.tf](./versions.tf) | Version pins. |  |  |
| [vpcsc.tf](./vpcsc.tf) | VPC Service Controls configuration. |  |  |
| [workforce.tf](./workforce.tf) | Optional organization-level Workforce Identity Federation resources. |  | <code>google_iam_workforce_pool</code> · <code>google_iam_workforce_pool_provider</code> |

## Variables

| name | description | type | required | default | producer |
|---|---|:---:|:---:|:---:|:---:|
| [billing_project](variables.tf#L31) | Billing and quota project ID used by the Terraform providers. | <code>string</code> | ✓ |  |  |
| [organization_id](variables.tf#L89) | GCP Organization ID used for folder bootstrap, Workforce Identity Federation, and VPC-SC perimeters. | <code>string</code> | ✓ |  |  |
| [project_id](variables.tf#L120) | GCP project ID to create (when project_create_config is set) or reuse. | <code>string</code> | ✓ |  |  |
| [access_policy](variables.tf#L19) | Existing Access Context Manager policy ID (if null and VPC-SC is enabled, a scoped access policy is created). | <code>number</code> |  | <code>null</code> |  |
| [allow_service_account_key_creation](variables.tf#L25) | Override iam.disableServiceAccountKeyCreation org policy to false on the SecOps project (opt-in only for legacy key-based feeds such as Google Workspace Domain-Wide Delegation). | <code>bool</code> |  | <code>false</code> |  |
| [cmek_config](variables.tf#L36) | CMEK configuration for Google SecOps. Use a single-region location colocated with the SecOps instance (for example, europe-west1 for eu multi-region or us-central1 for us multi-region). | <code title="object&#40;&#123;&#10;  enabled             &#61; optional&#40;bool, false&#41;&#10;  location            &#61; optional&#40;string, &#34;europe-west1&#34;&#41;&#10;  keyring_name        &#61; optional&#40;string, &#34;secops-keyring&#34;&#41;&#10;  key_name            &#61; optional&#40;string, &#34;secops-key&#34;&#41;&#10;  rotation_period     &#61; optional&#40;string, &#34;7776000s&#34;&#41;&#10;  protection_level    &#61; optional&#40;string, &#34;SOFTWARE&#34;&#41;&#10;  grant_service_agent &#61; optional&#40;bool, true&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [essential_contacts](variables.tf#L61) | List of essential contact email addresses for Google Cloud project product and platform notifications. | <code>list&#40;string&#41;</code> |  | <code>&#91;&#93;</code> |  |
| [factories_config](variables.tf#L67) | Paths to folders and files that enable VPC-SC factory functionality. | <code title="object&#40;&#123;&#10;  dataset &#61; optional&#40;string, &#34;vpcsc&#34;&#41;&#10;  paths &#61; optional&#40;object&#40;&#123;&#10;    access_levels       &#61; optional&#40;string, &#34;access-levels&#34;&#41;&#10;    egress_policies     &#61; optional&#40;string, &#34;egress-policies&#34;&#41;&#10;    ingress_policies    &#61; optional&#40;string, &#34;ingress-policies&#34;&#41;&#10;    perimeters          &#61; optional&#40;string, &#34;perimeters&#34;&#41;&#10;    restricted_services &#61; optional&#40;string, &#34;restricted-services.yaml&#34;&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [onboarding_principals](variables.tf#L83) | Optional list of IAM principals (for example, group:secops-onboarding@example.com) granted the least-privilege roles required to complete Step 2 SecOps onboarding on the project. | <code>list&#40;string&#41;</code> |  | <code>&#91;&#93;</code> |  |
| [project_create_config](variables.tf#L94) | Create a new GCP project instead of reusing an existing one. | <code title="object&#40;&#123;&#10;  billing_account  &#61; string&#10;  parent           &#61; optional&#40;string&#41;&#10;  bootstrap_folder &#61; optional&#40;bool, false&#41;&#10;  folder_name      &#61; optional&#40;string, &#34;SecOps&#34;&#41;&#10;  folder_parent    &#61; optional&#40;string&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>null</code> |  |
| [vpc_sc_config](variables.tf#L125) | VPC Service Controls configuration for the Google SecOps project. | <code title="object&#40;&#123;&#10;  enabled               &#61; optional&#40;bool, false&#41;&#10;  enforce               &#61; optional&#40;bool, false&#41;&#10;  scc_enabled           &#61; optional&#40;bool, false&#41;&#10;  cmek_enabled          &#61; optional&#40;bool, false&#41;&#10;  cmek_project_number   &#61; optional&#40;string&#41;&#10;  soar_service_accounts &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;  access_policy_title   &#61; optional&#40;string, &#34;secops&#34;&#41;&#10;  perimeter_name        &#61; optional&#40;string, &#34;secops&#34;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [workforce_identity_config](variables.tf#L149) | Optional organization-level Workforce Identity Federation pool and SAML/OIDC providers for third-party SSO into Google SecOps. Requires roles/iam.workforcePoolAdmin at the organization level. Omit or leave disabled when using Cloud Identity. | <code title="object&#40;&#123;&#10;  enabled          &#61; optional&#40;bool, false&#41;&#10;  create_pool      &#61; optional&#40;bool, true&#41;&#10;  pool_id          &#61; optional&#40;string, &#34;secops-workforce-pool&#34;&#41;&#10;  display_name     &#61; optional&#40;string, &#34;Google SecOps Workforce Pool&#34;&#41;&#10;  description      &#61; optional&#40;string, &#34;Workforce Identity Federation pool for Google SecOps SSO.&#34;&#41;&#10;  disabled         &#61; optional&#40;bool, false&#41;&#10;  session_duration &#61; optional&#40;string, &#34;3600s&#34;&#41;&#10;  access_restrictions &#61; optional&#40;object&#40;&#123;&#10;    allowed_services            &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    disable_programmatic_signin &#61; optional&#40;bool, false&#41;&#10;  &#125;&#41;&#41;&#10;  providers &#61; optional&#40;map&#40;object&#40;&#123;&#10;    display_name           &#61; optional&#40;string&#41;&#10;    description            &#61; optional&#40;string&#41;&#10;    disabled               &#61; optional&#40;bool, false&#41;&#10;    detailed_audit_logging &#61; optional&#40;bool, true&#41;&#10;    attribute_mapping      &#61; map&#40;string&#41;&#10;    attribute_condition    &#61; optional&#40;string&#41;&#10;    saml &#61; optional&#40;object&#40;&#123;&#10;      idp_metadata_xml      &#61; optional&#40;string&#41;&#10;      idp_metadata_xml_path &#61; optional&#40;string&#41;&#10;    &#125;&#41;&#41;&#10;    oidc &#61; optional&#40;object&#40;&#123;&#10;      issuer_uri &#61; string&#10;      client_id  &#61; string&#10;      jwks_json  &#61; optional&#40;string&#41;&#10;      web_sso_config &#61; optional&#40;object&#40;&#123;&#10;        response_type             &#61; optional&#40;string, &#34;CODE&#34;&#41;&#10;        assertion_claims_behavior &#61; optional&#40;string, &#34;MERGE_USER_INFO_OVER_ID_TOKEN_CLAIMS&#34;&#41;&#10;        additional_scopes         &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;      &#125;&#41;&#41;&#10;    &#125;&#41;&#41;&#10;    extra_attributes_oauth2_client &#61; optional&#40;object&#40;&#123;&#10;      attributes_type &#61; string&#10;      issuer_uri      &#61; string&#10;      client_id       &#61; string&#10;      filter          &#61; optional&#40;string&#41;&#10;    &#125;&#41;&#41;&#10;  &#125;&#41;&#41;, &#123;&#125;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [workforce_identity_secrets](variables.tf#L247) | Sensitive OIDC client secrets for Workforce Identity Federation providers, keyed by provider ID in workforce_identity_config.providers. Supply via environment variables (TF_VAR_workforce_identity_secrets) or a secret store rather than committing to source control. | <code title="map&#40;object&#40;&#123;&#10;  oidc_client_secret             &#61; optional&#40;string&#41;&#10;  extra_attributes_client_secret &#61; optional&#40;string&#41;&#10;&#125;&#41;&#41;">map&#40;object&#40;&#123;&#8230;&#125;&#41;&#41;</code> |  | <code>&#123;&#125;</code> |  |

## Outputs

| name | description | sensitive | consumers |
|---|---|:---:|---|
| [access_policy_id](outputs.tf#L19) | Access Context Manager policy ID when VPC-SC is enabled. |  |  |
| [chronicle_service_agent](outputs.tf#L24) | Chronicle service agent email provisioned on the SecOps project. |  |  |
| [folder_id](outputs.tf#L29) | SecOps folder ID if created by bootstrap_folder. |  |  |
| [kms_key_id](outputs.tf#L34) | Cloud KMS CryptoKey resource ID for Google SecOps CMEK onboarding, if enabled. |  |  |
| [project_id](outputs.tf#L39) | Google SecOps GCP project ID (pass to Stage 1). |  |  |
| [project_number](outputs.tf#L44) | Google SecOps GCP project number. |  |  |
| [vpc_sc_perimeter](outputs.tf#L49) | VPC Service Controls perimeter resource for the SecOps project, if enabled. | ✓ |  |
| [workforce_pool_id](outputs.tf#L55) | Workforce Identity Federation pool ID (select during Step 2 SecOps onboarding), if enabled. |  |  |
| [workforce_pool_name](outputs.tf#L60) | Full Workforce Identity Federation pool resource name (locations/global/workforcePools/<pool_id>), if enabled. |  |  |
| [workforce_principal_set_prefix](outputs.tf#L72) | IAM principalSet prefix for binding federated IdP groups in Stage 1 (append /group/<group_id>), if enabled. |  |  |
| [workforce_provider_ids](outputs.tf#L81) | Map of configured Workforce Identity Federation provider IDs, if enabled. |  |  |
<!-- END TFDOC -->
