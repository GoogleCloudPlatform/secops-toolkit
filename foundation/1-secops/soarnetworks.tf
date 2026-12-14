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

# tfdoc:file:description SecOps SOAR internal network ranges (optional RFC 1918 baseline merged with user definitions).

locals {
  default_soar_networks = (
    var.soar_baseline_config.enabled && var.soar_baseline_config.include_rfc1918_networks
    ) ? {
    rfc1918_10 = {
      display_name = "RFC1918-10"
      address      = "10.0.0.0/8"
      environments = var.soar_baseline_config.default_environments
      priority     = 100
    }
    rfc1918_172_16 = {
      display_name = "RFC1918-172-16"
      address      = "172.16.0.0/12"
      environments = var.soar_baseline_config.default_environments
      priority     = 100
    }
    rfc1918_192_168 = {
      display_name = "RFC1918-192-168"
      address      = "192.168.0.0/16"
      environments = var.soar_baseline_config.default_environments
      priority     = 100
    }
  } : {}

  effective_soar_networks = merge(local.default_soar_networks, var.secops_soar_networks)
}

resource "google_chronicle_soar_network" "default" {
  for_each = local.effective_soar_networks

  project           = module.project.project_id
  location          = var.secops_instance_config.region
  instance          = var.secops_instance_config.customer_id
  display_name      = each.value.display_name
  address           = each.value.address
  environments_json = jsonencode(each.value.environments)
  priority          = each.value.priority
}
