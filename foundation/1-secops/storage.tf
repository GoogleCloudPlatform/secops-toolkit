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

# tfdoc:file:description Optional Cloud Storage staging bucket for batch log ingestion feeds with optional per-stage CMEK.

module "gcs_ingestion_bucket" {
  count                       = var.gcs_ingestion_bucket_config.enabled ? 1 : 0
  source                      = "github.com/GoogleCloudPlatform/cloud-foundation-fabric//modules/gcs?ref=v60.0.0"
  project_id                  = module.project.project_id
  name                        = coalesce(var.gcs_ingestion_bucket_config.name, "${module.project.project_id}-secops-ingestion")
  location                    = coalesce(var.gcs_ingestion_bucket_config.location, var.regions.primary)
  storage_class               = var.gcs_ingestion_bucket_config.storage_class
  force_destroy               = var.gcs_ingestion_bucket_config.force_destroy
  versioning                  = var.gcs_ingestion_bucket_config.versioning
  uniform_bucket_level_access = true
  public_access_prevention    = "enforced"
  encryption_key              = var.gcs_ingestion_bucket_config.kms_key_id
  labels                      = var.gcs_ingestion_bucket_config.labels
  lifecycle_rules = var.gcs_ingestion_bucket_config.lifecycle_age_days != null ? {
    auto_delete_ingested_logs = {
      action = {
        type = "Delete"
      }
      condition = {
        age = var.gcs_ingestion_bucket_config.lifecycle_age_days
      }
    }
  } : {}
  iam_bindings_additive = merge(
    {
      for idx, member in var.gcs_ingestion_bucket_config.readers : "reader-${idx}" => {
        member = member
        role   = "roles/storage.objectViewer"
      }
    },
    {
      for idx, member in var.gcs_ingestion_bucket_config.writers : "writer-${idx}" => {
        member = member
        role   = "roles/storage.objectCreator"
      }
    },
  )
}
