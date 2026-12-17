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

# tfdoc:file:description Module outputs.

output "access_policy_id" {
  description = "Access Context Manager policy ID when VPC-SC is enabled."
  value       = try(module.vpc-sc["secops"].id, null)
}

output "chronicle_service_agent" {
  description = "Chronicle service agent email provisioned on the SecOps project."
  value       = try(module.project.service_agents["chronicle"].email, null)
}

output "folder_id" {
  description = "SecOps folder ID if created by bootstrap_folder."
  value       = try(module.secops_folder[0].id, null)
}

output "kms_key_id" {
  description = "Cloud KMS CryptoKey resource ID for Google SecOps CMEK onboarding, if enabled."
  value       = try(module.kms[0].key_ids[var.cmek_config.key_name], null)
}

output "project_id" {
  description = "Google SecOps GCP project ID (pass to Stage 1)."
  value       = module.project.project_id
}

output "project_number" {
  description = "Google SecOps GCP project number."
  value       = module.project.number
}

output "vpc_sc_perimeter" {
  description = "VPC Service Controls perimeter resource for the SecOps project, if enabled."
  sensitive   = true
  value       = try(module.vpc-sc["secops"].perimeters[var.vpc_sc_config.perimeter_name], null)
}

output "workforce_pool_id" {
  description = "Workforce Identity Federation pool ID (select during Step 2 SecOps onboarding), if enabled."
  value       = local.workforce_pool_id
}

output "workforce_pool_name" {
  description = "Full Workforce Identity Federation pool resource name (locations/global/workforcePools/<pool_id>), if enabled."
  value = (
    var.workforce_identity_config.enabled
    ? try(
      google_iam_workforce_pool.secops[0].name,
      "locations/global/workforcePools/${var.workforce_identity_config.pool_id}"
    )
    : null
  )
}

output "workforce_principal_set_prefix" {
  description = "IAM principalSet prefix for binding federated IdP groups in Stage 1 (append /group/<group_id>), if enabled."
  value = (
    var.workforce_identity_config.enabled
    ? "principalSet://iam.googleapis.com/locations/global/workforcePools/${local.workforce_pool_id}"
    : null
  )
}

output "workforce_provider_ids" {
  description = "Map of configured Workforce Identity Federation provider IDs, if enabled."
  value = {
    for k, v in google_iam_workforce_pool_provider.providers : k => v.provider_id
  }
}
