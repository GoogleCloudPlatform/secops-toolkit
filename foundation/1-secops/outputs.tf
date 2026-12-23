# Copyright 2026 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     https://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# tfdoc:file:description Module outputs.

output "automation_service_accounts" {
  description = "Map of optional Day-2 CI/CD automation service account emails."
  value       = { for k, v in module.automation_sa : k => v.email }
}

output "bigquery_export_id" {
  description = "Google SecOps BigQuery export resource ID, if enabled."
  value       = try(google_chronicle_big_query_export.default[0].id, null)
}

output "case_tags" {
  description = "Map of provisioned SecOps SOAR case tag definition resource names."
  value       = { for k, v in google_chronicle_case_tag_definition.default : k => v.name }
}

output "custom_lists" {
  description = "Map of provisioned SecOps SOAR custom list resource names."
  value       = { for k, v in google_chronicle_custom_list.default : k => v.name }
}

output "custom_roles" {
  description = "Map of SecOps custom role names to full GCP custom role IDs."
  value       = module.project.custom_role_id
}

output "environments" {
  description = "Map of provisioned SecOps SOAR environment resource names."
  value       = { for k, v in google_chronicle_environment.default : k => v.name }
}

output "gcs_ingestion_bucket" {
  description = "Optional Cloud Storage ingestion staging bucket name."
  value       = try(module.gcs_ingestion_bucket[0].name, null)
}

output "ingestion_api_secret_ids" {
  description = "Map of Secret Manager secret IDs for Ingestion API service accounts with create_key enabled."
  value = {
    for k, _ in local.ingestion_api_key_sas :
    k => try(module.secops-tenant-secrets[0].ids["secops-ingestion-api-key-${k}"], null)
  }
}

output "ingestion_api_service_accounts" {
  description = "Map of Google SecOps Ingestion API service account emails."
  value       = { for k, v in module.ingestion_api_sa : k => v.email }
}

output "monitoring_dashboard_id" {
  description = "Cloud Monitoring SecOps ingestion dashboard resource ID, if monitoring is enabled."
  value       = try(module.secops_monitoring[0].dashboard_id, null)
}

output "monitoring_dashboard_ids" {
  description = "Map of deployed Cloud Monitoring SecOps dashboard resource IDs, if monitoring is enabled."
  value       = try(module.secops_monitoring[0].dashboard_ids, {})
}

output "monitoring_platform_dashboard_id" {
  description = "Cloud Monitoring SecOps API, rules, and platform dashboard resource ID, if monitoring is enabled."
  value       = try(module.secops_monitoring[0].platform_dashboard_id, null)
}

output "project_id" {
  description = "SecOps project ID."
  value       = module.project.project_id
}

output "soar_networks" {
  description = "Map of provisioned SecOps SOAR network resource names."
  value       = { for k, v in google_chronicle_soar_network.default : k => v.name }
}

output "watchlists" {
  description = "Map of provisioned Google SecOps watchlist resource names."
  value       = { for k, v in google_chronicle_watchlist.default : k => v.name }
}

output "webhook_feeds" {
  description = "Map of provisioned webhook feed IDs."
  value       = module.webhook_feeds.feeds_id
}

output "workload_identity_pool_id" {
  description = "Workload Identity Pool resource name for Day-2 automation pipelines, if configured."
  value       = local.effective_wif_pool_name
}

output "workload_identity_provider_id" {
  description = "Workload Identity Provider resource name for Day-2 automation pipelines, if created by Stage 1."
  value = try(
    module.project.workload_identity_provider_ids["${var.automation_config.wif_config.pool_id}/${var.automation_config.wif_config.provider_id}"],
    null,
  )
}

output "workspace_service_account_client_id" {
  description = "OAuth2 client ID (unique_id) of the Workspace integration service account for Domain-Wide Delegation setup."
  value       = try(module.workspace-integration-sa[0].unique_id, null)
}
