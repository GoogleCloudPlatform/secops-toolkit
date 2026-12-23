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

# tfdoc:file:description Project APIs, custom roles, IAM bindings, Chronicle audit logs, optional WIF pool, and webhook API key.

locals {
  secops_api_key_secret_key   = "secops-feeds-api-key"
  secops_workspace_int_sa_key = "secops-workspace-ing-sa-key"
  secops_feeds_api_path       = "/projects/${module.project.project_id}/locations/${var.secops_instance_config.region}/instances/${var.secops_instance_config.customer_id}/feeds"

  secops_iam = {
    for k, v in var.iam : k => {
      roles = [
        for role in v.roles :
        contains(keys(module.project.custom_role_id), role)
        ? module.project.custom_role_id[role]
        : role
      ]
      scopes = coalesce(v.scopes, [])
    }
  }

  ingestion_api_sas = var.ingestion_api_config.enabled ? var.ingestion_api_config.service_accounts : {}
  ingestion_api_key_sas = {
    for k, v in local.ingestion_api_sas : k => v if v.create_key
  }

  create_wif_pool = (
    var.automation_config.enabled &&
    var.automation_config.wif_config.enabled &&
    var.automation_config.wif_config.existing_pool_name == null
  )

  needs_secret_manager = (
    length(var.webhook_feeds_config) > 0 ||
    length(local.ingestion_api_key_sas) > 0 ||
    var.third_party_integration_config.workspace != null ||
    try(var.third_party_integration_config.azure_ad.secret_manager_config, null) != null ||
    try(var.third_party_integration_config.okta.secret_manager_config, null) != null
  )

  chronicle_audit_config = merge(
    var.audit_logs_config.admin_read ? {
      ADMIN_READ = { exempted_members = var.audit_logs_config.exempted_members }
    } : {},
    var.audit_logs_config.data_read ? {
      DATA_READ = { exempted_members = var.audit_logs_config.exempted_members }
    } : {},
    var.audit_logs_config.data_write ? {
      DATA_WRITE = { exempted_members = var.audit_logs_config.exempted_members }
    } : {},
  )

  project_wif_pools = local.create_wif_pool ? {
    (var.automation_config.wif_config.pool_id) = {
      display_name = var.automation_config.wif_config.pool_display_name
      description  = var.automation_config.wif_config.pool_description
      providers = {
        (var.automation_config.wif_config.provider_id) = {
          display_name        = var.automation_config.wif_config.provider_display_name
          description         = var.automation_config.wif_config.provider_description
          attribute_condition = var.automation_config.wif_config.attribute_condition
          attribute_mapping   = var.automation_config.wif_config.attribute_mapping
          identity_provider = {
            oidc = {
              allowed_audiences = var.automation_config.wif_config.allowed_audiences
              issuer_uri        = var.automation_config.wif_config.issuer_uri
              template          = var.automation_config.wif_config.issuer_uri == null ? var.automation_config.wif_config.provider_template : null
            }
          }
        }
      }
    }
  } : {}
}

module "project" {
  source        = "github.com/GoogleCloudPlatform/cloud-foundation-fabric//modules/project?ref=v60.0.0"
  name          = var.project_id
  project_reuse = var._tests ? null : {}
  services = concat(
    var.monitoring_config.enabled ? ["monitoring.googleapis.com"] : [],
    local.monitoring_needs_logging ? ["logging.googleapis.com"] : [],
    length(var.webhook_feeds_config) > 0 ? ["apikeys.googleapis.com"] : [],
    local.needs_secret_manager ? ["secretmanager.googleapis.com"] : [],
    var.gcs_ingestion_bucket_config.enabled ? ["storage.googleapis.com"] : [],
    local.create_wif_pool ? [
      "iam.googleapis.com",
      "iamcredentials.googleapis.com",
      "sts.googleapis.com",
    ] : [],
    var.third_party_integration_config.workspace != null ? [
      "admin.googleapis.com",
      "alertcenter.googleapis.com",
    ] : [],
  )
  logging_data_access = (
    var.audit_logs_config.enabled && length(local.chronicle_audit_config) > 0
  ) ? { "chronicle.googleapis.com" = local.chronicle_audit_config } : {}
  workload_identity_pools = local.project_wif_pools
  custom_roles            = {}
  iam_bindings_additive = merge(
    {
      for group in var.secops_group_principals.admins :
      "${group}-admins" => {
        member = "group:${group}"
        role   = "roles/chronicle.admin"
      }
    },
    {
      for group in var.secops_group_principals.editors :
      "${group}-editors" => {
        member = "group:${group}"
        role   = "roles/chronicle.editor"
      }
    },
    {
      for group in var.secops_group_principals.viewers :
      "${group}-viewers" => {
        member = "group:${group}"
        role   = "roles/chronicle.viewer"
      }
    },
    {
      for group in var.secops_group_principals.soar_admins :
      "${group}-soar-admins" => {
        member = "group:${group}"
        role   = "roles/chronicle.soarAdmin"
      }
    },
    {
      for k, v in local.secops_iam :
      "${k}-datarbac" => {
        member = k
        role   = "roles/chronicle.restrictedDataAccess"
        condition = {
          expression  = join(" || ", [for scope in v.scopes : "resource.name.endsWith('/${scope}')"])
          title       = "datarbac"
          description = "Data RBAC scope restriction for ${k}"
        }
      } if length(v.scopes) > 0
    }
  )
  iam_by_principals_additive = {
    for k, v in local.secops_iam : k => v.roles
  }
  factories_config = {
    custom_roles = "data/custom_roles"
  }
}

resource "google_apikeys_key" "feed_api_key" {
  count        = length(var.webhook_feeds_config) == 0 ? 0 : 1
  project      = module.project.project_id
  name         = "secops-feeds-key"
  display_name = "SecOps Feeds API Key"

  restrictions {
    api_targets {
      service = "chronicle.googleapis.com"
    }
  }
}
