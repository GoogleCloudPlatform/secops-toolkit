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

# tfdoc:file:description SecOps SOAR environments.

resource "google_chronicle_environment" "default" {
  for_each = var.secops_envs

  project             = module.project.project_id
  location            = var.secops_instance_config.region
  instance            = var.secops_instance_config.customer_id
  display_name        = each.value.display_name
  description         = each.value.description
  contact             = each.value.contact
  contact_emails      = each.value.contact_email
  contact_phone       = each.value.contact_phone
  retention_duration  = each.value.retention_duration
  instance_uri        = each.value.instance_uri
  aliases_json        = length(each.value.aliases) > 0 ? jsonencode(each.value.aliases) : null
  deletion_protection = each.value.deletion_protection
}
