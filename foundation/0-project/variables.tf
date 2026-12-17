/**
 * Copyright 2026 Google LLC
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *      http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

# tfdoc:file:description Module variables.

variable "access_policy" {
  description = "Existing Access Context Manager policy ID (if null and VPC-SC is enabled, a scoped access policy is created)."
  type        = number
  default     = null
}

variable "allow_service_account_key_creation" {
  description = "Override iam.disableServiceAccountKeyCreation org policy to false on the SecOps project (opt-in only for legacy key-based feeds such as Google Workspace Domain-Wide Delegation)."
  type        = bool
  default     = false
}

variable "billing_project" {
  description = "Billing and quota project ID used by the Terraform providers."
  type        = string
}

variable "cmek_config" {
  description = "CMEK configuration for Google SecOps. Use a single-region location colocated with the SecOps instance (for example, europe-west1 for eu multi-region or us-central1 for us multi-region)."
  type = object({
    enabled             = optional(bool, false)
    location            = optional(string, "europe-west1")
    keyring_name        = optional(string, "secops-keyring")
    key_name            = optional(string, "secops-key")
    rotation_period     = optional(string, "7776000s")
    protection_level    = optional(string, "SOFTWARE")
    grant_service_agent = optional(bool, true)
  })
  nullable = false
  default  = {}

  validation {
    condition     = !var.cmek_config.enabled || !contains(["global", "us", "eu", "europe", "asia"], lower(var.cmek_config.location))
    error_message = "cmek_config.location must be a single Google Cloud region (for example, 'europe-west1' for EU multi-region or 'us-central1' for US multi-region), not a multi-region or global location."
  }

  validation {
    condition     = contains(["SOFTWARE", "HSM"], var.cmek_config.protection_level)
    error_message = "cmek_config.protection_level must be 'SOFTWARE' or 'HSM'."
  }
}

variable "essential_contacts" {
  description = "List of essential contact email addresses for Google Cloud project product and platform notifications."
  type        = list(string)
  default     = []
}

variable "factories_config" {
  description = "Paths to folders and files that enable VPC-SC factory functionality."
  type = object({
    dataset = optional(string, "vpcsc")
    paths = optional(object({
      access_levels       = optional(string, "access-levels")
      egress_policies     = optional(string, "egress-policies")
      ingress_policies    = optional(string, "ingress-policies")
      perimeters          = optional(string, "perimeters")
      restricted_services = optional(string, "restricted-services.yaml")
    }), {})
  })
  nullable = false
  default  = {}
}

variable "onboarding_principals" {
  description = "Optional list of IAM principals (for example, group:secops-onboarding@example.com) granted the least-privilege roles required to complete Step 2 SecOps onboarding on the project."
  type        = list(string)
  default     = []
}

variable "organization_id" {
  description = "GCP Organization ID used for folder bootstrap, Workforce Identity Federation, and VPC-SC perimeters."
  type        = string
}

variable "project_create_config" {
  description = "Create a new GCP project instead of reusing an existing one."
  type = object({
    billing_account  = string
    parent           = optional(string)
    bootstrap_folder = optional(bool, false)
    folder_name      = optional(string, "SecOps")
    folder_parent    = optional(string)
  })
  default = null

  validation {
    condition = var.project_create_config == null ? true : (
      (var.project_create_config.parent != null ? 1 : 0) + (var.project_create_config.bootstrap_folder == true ? 1 : 0) <= 1
    )
    error_message = "Only one of 'parent' or 'bootstrap_folder' can be set at the same time."
  }

  validation {
    condition = var.project_create_config == null ? true : (
      var.project_create_config.folder_parent == null || var.project_create_config.bootstrap_folder == true
    )
    error_message = "'folder_parent' can only be set when 'bootstrap_folder' is true."
  }
}

variable "project_id" {
  description = "GCP project ID to create (when project_create_config is set) or reuse."
  type        = string
}

variable "vpc_sc_config" {
  description = "VPC Service Controls configuration for the Google SecOps project."
  type = object({
    enabled               = optional(bool, false)
    enforce               = optional(bool, false)
    scc_enabled           = optional(bool, false)
    cmek_enabled          = optional(bool, false)
    cmek_project_number   = optional(string)
    soar_service_accounts = optional(list(string), [])
    access_policy_title   = optional(string, "secops")
    perimeter_name        = optional(string, "secops")
  })
  nullable = false
  default  = {}

  validation {
    condition = alltrue([
      for sa in var.vpc_sc_config.soar_service_accounts :
      can(regex("^serviceAccount:", sa))
    ])
    error_message = "Every entry in vpc_sc_config.soar_service_accounts must start with 'serviceAccount:'."
  }
}

variable "workforce_identity_config" {
  description = "Optional organization-level Workforce Identity Federation pool and SAML/OIDC providers for third-party SSO into Google SecOps. Requires roles/iam.workforcePoolAdmin at the organization level. Omit or leave disabled when using Cloud Identity."
  type = object({
    enabled          = optional(bool, false)
    create_pool      = optional(bool, true)
    pool_id          = optional(string, "secops-workforce-pool")
    display_name     = optional(string, "Google SecOps Workforce Pool")
    description      = optional(string, "Workforce Identity Federation pool for Google SecOps SSO.")
    disabled         = optional(bool, false)
    session_duration = optional(string, "3600s")
    access_restrictions = optional(object({
      allowed_services            = optional(list(string), [])
      disable_programmatic_signin = optional(bool, false)
    }))
    providers = optional(map(object({
      display_name           = optional(string)
      description            = optional(string)
      disabled               = optional(bool, false)
      detailed_audit_logging = optional(bool, true)
      attribute_mapping      = map(string)
      attribute_condition    = optional(string)
      saml = optional(object({
        idp_metadata_xml      = optional(string)
        idp_metadata_xml_path = optional(string)
      }))
      oidc = optional(object({
        issuer_uri = string
        client_id  = string
        jwks_json  = optional(string)
        web_sso_config = optional(object({
          response_type             = optional(string, "CODE")
          assertion_claims_behavior = optional(string, "MERGE_USER_INFO_OVER_ID_TOKEN_CLAIMS")
          additional_scopes         = optional(list(string), [])
        }))
      }))
      extra_attributes_oauth2_client = optional(object({
        attributes_type = string
        issuer_uri      = string
        client_id       = string
        filter          = optional(string)
      }))
    })), {})
  })
  nullable = false
  default  = {}

  validation {
    condition     = !var.workforce_identity_config.enabled || can(regex("^[a-z0-9][a-z0-9-]{4,61}[a-z0-9]$", var.workforce_identity_config.pool_id))
    error_message = "workforce_identity_config.pool_id must be 6-63 lowercase letters, digits, or hyphens and start/end with a letter or digit."
  }

  validation {
    condition = !var.workforce_identity_config.enabled || alltrue([
      for _, p in var.workforce_identity_config.providers :
      (p.saml != null ? 1 : 0) + (p.oidc != null ? 1 : 0) == 1
    ])
    error_message = "Each provider in workforce_identity_config.providers must configure exactly one of 'saml' or 'oidc'."
  }

  validation {
    condition = !var.workforce_identity_config.enabled || alltrue([
      for _, p in var.workforce_identity_config.providers :
      p.saml == null ? true : ((p.saml.idp_metadata_xml != null ? 1 : 0) + (p.saml.idp_metadata_xml_path != null ? 1 : 0) == 1)
    ])
    error_message = "Each SAML provider must set exactly one of 'idp_metadata_xml' or 'idp_metadata_xml_path'."
  }

  validation {
    condition = !var.workforce_identity_config.enabled || alltrue([
      for _, p in var.workforce_identity_config.providers :
      contains(keys(p.attribute_mapping), "google.subject")
    ])
    error_message = "Each provider's attribute_mapping must include at least 'google.subject' (and 'google.groups' plus SOAR attributes for unified Google SecOps)."
  }

  validation {
    condition = !var.workforce_identity_config.enabled || alltrue([
      for _, p in var.workforce_identity_config.providers :
      p.extra_attributes_oauth2_client == null ? true : contains(
        ["AZURE_AD_GROUPS_MAIL", "AZURE_AD_GROUPS_ID", "AZURE_AD_GROUPS_DISPLAY_NAME"],
        p.extra_attributes_oauth2_client.attributes_type
      )
    ])
    error_message = "extra_attributes_oauth2_client.attributes_type must be one of AZURE_AD_GROUPS_MAIL, AZURE_AD_GROUPS_ID, or AZURE_AD_GROUPS_DISPLAY_NAME."
  }

  validation {
    condition = !var.workforce_identity_config.enabled || alltrue([
      for _, p in var.workforce_identity_config.providers :
      try(p.oidc.web_sso_config, null) == null ? true : (
        contains(["CODE", "ID_TOKEN"], p.oidc.web_sso_config.response_type) &&
        contains(["MERGE_USER_INFO_OVER_ID_TOKEN_CLAIMS", "ONLY_ID_TOKEN_CLAIMS"], p.oidc.web_sso_config.assertion_claims_behavior)
      )
    ])
    error_message = "oidc.web_sso_config must use valid response_type (CODE or ID_TOKEN) and assertion_claims_behavior (MERGE_USER_INFO_OVER_ID_TOKEN_CLAIMS or ONLY_ID_TOKEN_CLAIMS)."
  }
}

variable "workforce_identity_secrets" {
  description = "Sensitive OIDC client secrets for Workforce Identity Federation providers, keyed by provider ID in workforce_identity_config.providers. Supply via environment variables (TF_VAR_workforce_identity_secrets) or a secret store rather than committing to source control."
  type = map(object({
    oidc_client_secret             = optional(string)
    extra_attributes_client_secret = optional(string)
  }))
  sensitive = true
  nullable  = false
  default   = {}
}
