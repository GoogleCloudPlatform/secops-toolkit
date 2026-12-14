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

# tfdoc:file:description Optional Day-2 CI/CD automation service accounts and Workload Identity Federation bindings.

locals {
  automation_pipelines = var.automation_config.enabled ? {
    for k, v in var.automation_config.pipelines : k => v if v.enabled
  } : {}

  effective_wif_pool_name = (
    var.automation_config.enabled && var.automation_config.wif_config.enabled
    ? (
      var.automation_config.wif_config.existing_pool_name != null
      ? var.automation_config.wif_config.existing_pool_name
      : try(module.project.workload_identity_pool_ids[var.automation_config.wif_config.pool_id], null)
    )
    : null
  )
}

module "automation_sa" {
  for_each     = local.automation_pipelines
  source       = "github.com/GoogleCloudPlatform/cloud-foundation-fabric//modules/iam-service-account?ref=v60.0.0"
  project_id   = module.project.project_id
  name         = coalesce(each.value.name, "secops-${replace(each.key, "_", "-")}")
  display_name = coalesce(each.value.display_name, "SecOps Automation (${each.key})")
  description  = coalesce(each.value.description, "Day-2 CI/CD automation service account for ${each.key}.")
  iam_project_bindings = {
    for idx, role in coalesce(each.value.roles, []) : "role-${idx}" => {
      project_id = module.project.project_id
      role = (
        contains(keys(module.project.custom_role_id), role)
        ? module.project.custom_role_id[role]
        : role
      )
    }
  }
  iam_bindings_additive = merge(
    {
      for idx, principal in each.value.wif_principals : "wif-principal-${idx}" => {
        member = principal
        role   = "roles/iam.workloadIdentityUser"
      }
    },
    var.automation_config.wif_config.enabled ? {
      for idx, repo in each.value.wif_repositories : "wif-repo-${idx}" => {
        member = "principalSet://iam.googleapis.com/${local.effective_wif_pool_name}/attribute.repository/${repo}"
        role   = "roles/iam.workloadIdentityUser"
      }
    } : {},
  )
}
