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

# tfdoc:file:description Project, folder, APIs, and onboarding IAM.

locals {
  project_parent = (
    var.project_create_config == null
    ? null
    : (
      var.project_create_config.bootstrap_folder
      ? module.secops_folder[0].id
      : coalesce(var.project_create_config.parent, "organizations/${var.organization_id}")
    )
  )
}

module "secops_folder" {
  count  = try(var.project_create_config.bootstrap_folder, false) ? 1 : 0
  source = "github.com/GoogleCloudPlatform/cloud-foundation-fabric//modules/folder?ref=v60.0.0"
  parent = coalesce(var.project_create_config.folder_parent, "organizations/${var.organization_id}")
  name   = var.project_create_config.folder_name
}

module "project" {
  source          = "github.com/GoogleCloudPlatform/cloud-foundation-fabric//modules/project?ref=v60.0.0"
  name            = var.project_id
  billing_account = try(var.project_create_config.billing_account, null)
  parent          = local.project_parent
  project_reuse   = var.project_create_config != null ? null : {}
  org_policies = var.allow_service_account_key_creation ? {
    "iam.disableServiceAccountKeyCreation" = {
      rules = [{ enforce = false }]
    }
  } : {}
  services = concat(
    [
      "chronicle.googleapis.com",
      "essentialcontacts.googleapis.com",
    ],
    var.cmek_config.enabled ? ["cloudkms.googleapis.com"] : []
  )
  contacts = {
    for email in var.essential_contacts : email => ["ALL"]
  }
  iam_by_principals_additive = {
    for principal in var.onboarding_principals : principal => [
      "roles/chronicle.admin",
      "roles/iam.roleViewer",
      "roles/resourcemanager.projectIamAdmin",
    ]
  }
}
