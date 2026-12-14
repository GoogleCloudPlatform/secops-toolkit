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

# tfdoc:file:description Customer-Managed Encryption Key (CMEK) resources.

module "kms" {
  source     = "github.com/GoogleCloudPlatform/cloud-foundation-fabric//modules/kms?ref=v60.0.0"
  count      = var.cmek_config.enabled ? 1 : 0
  project_id = module.project.project_id
  keyring = {
    location = var.cmek_config.location
    name     = var.cmek_config.keyring_name
  }
  keys = {
    (var.cmek_config.key_name) = {
      rotation_period = var.cmek_config.rotation_period
      version_template = {
        algorithm        = "GOOGLE_SYMMETRIC_ENCRYPTION"
        protection_level = var.cmek_config.protection_level
      }
      iam_bindings_additive = var.cmek_config.grant_service_agent ? {
        chronicle_service_agent = {
          role   = "roles/cloudkms.cryptoKeyEncrypterDecrypter"
          member = module.project.service_agents["chronicle"].iam_email
        }
      } : {}
    }
  }
  depends_on = [module.project]
}
