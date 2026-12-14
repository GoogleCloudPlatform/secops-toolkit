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

# tfdoc:file:description Dedicated Google SecOps Ingestion API service accounts and optional keys.

module "ingestion_api_sa" {
  for_each     = local.ingestion_api_sas
  source       = "github.com/GoogleCloudPlatform/cloud-foundation-fabric//modules/iam-service-account?ref=v60.0.0"
  project_id   = module.project.project_id
  name         = coalesce(each.value.name, "secops-ingestion-${each.key}")
  display_name = coalesce(each.value.display_name, "SecOps Ingestion API (${each.key})")
  description  = each.value.description
  iam_project_bindings = {
    ingestion-api = {
      project_id = module.project.project_id
      role       = module.project.custom_role_id["SecOpsIngestionAPI"]
    }
  }
  iam_bindings_additive = merge(
    {
      for idx, principal in each.value.wif_principals : "wif-${idx}" => {
        member = principal
        role   = "roles/iam.workloadIdentityUser"
      }
    },
    {
      for idx, principal in each.value.token_creator_principals : "token-creator-${idx}" => {
        member = principal
        role   = "roles/iam.serviceAccountTokenCreator"
      }
    },
  )
}

resource "google_service_account_key" "ingestion_api_key" {
  for_each           = local.ingestion_api_key_sas
  service_account_id = module.ingestion_api_sa[each.key].email
}
