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

# tfdoc:file:description Secret Manager storage for webhook API key, webhook secrets, Workspace SA key, and optional Ingestion API SA keys.

module "secops-tenant-secrets" {
  count = (
    length(var.webhook_feeds_config) > 0 ||
    length(local.ingestion_api_key_sas) > 0 ||
    var.third_party_integration_config.workspace != null
  ) ? 1 : 0
  source     = "github.com/GoogleCloudPlatform/cloud-foundation-fabric//modules/secret-manager?ref=v60.0.0"
  project_id = module.project.project_id
  secrets = merge(
    length(var.webhook_feeds_config) == 0 ? {} : {
      (local.secops_api_key_secret_key) = {
        location = var.regions.primary
        kms_key  = var.secrets_config.kms_key_id
        versions = {
          latest = {
            enabled = true
            data = {
              value = google_apikeys_key.feed_api_key[0].key_string
            }
          }
        }
      }
    },
    {
      for k, _ in var.webhook_feeds_config : "secops-webhook-secret-${k}" => {
        location = var.regions.primary
        kms_key  = var.secrets_config.kms_key_id
        versions = {
          latest = {
            enabled = true
            data = {
              value = try(restful_operation.webhook_feeds_secret[k].output.secret, "")
            }
          }
        }
      }
    },
    {
      for k, v in local.ingestion_api_key_sas : "secops-ingestion-api-key-${k}" => {
        location = var.regions.primary
        kms_key  = v.kms_key_id != null ? v.kms_key_id : var.secrets_config.kms_key_id
        iam_bindings_additive = {
          for idx, member in v.secret_accessors : "accessor-${idx}" => {
            member = member
            role   = "roles/secretmanager.secretAccessor"
          }
        }
        versions = {
          latest = {
            enabled = true
            data = {
              value = google_service_account_key.ingestion_api_key[k].private_key
            }
          }
        }
      }
    },
    var.third_party_integration_config.workspace == null ? {} : {
      (local.secops_workspace_int_sa_key) = {
        location = var.regions.primary
        kms_key  = var.secrets_config.kms_key_id
        versions = {
          latest = {
            enabled = true
            data = {
              value = google_service_account_key.workspace_integration_key[0].private_key
            }
          }
        }
      }
    }
  )
}
