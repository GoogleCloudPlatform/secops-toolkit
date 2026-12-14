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
  description = "GCP Organization ID used for folder bootstrap and VPC-SC perimeters."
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
