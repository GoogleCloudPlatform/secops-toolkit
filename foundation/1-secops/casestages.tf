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

# tfdoc:file:description SecOps SOAR case stages (optional baseline merged with user definitions).

locals {
  default_soar_case_stages = (
    var.soar_baseline_config.enabled && var.soar_baseline_config.include_case_stages
    ) ? {
    triage = {
      display_name = "Triage"
      order        = 1
    }
    investigation = {
      display_name = "Investigation"
      order        = 2
    }
    containment = {
      display_name = "Containment"
      order        = 3
    }
    remediation = {
      display_name = "Remediation"
      order        = 4
    }
    post_incident_review = {
      display_name = "Post-Incident Review"
      order        = 5
    }
  } : {}

  effective_case_stages = merge(local.default_soar_case_stages, var.secops_case_stages)
}

resource "google_chronicle_case_stage_definition" "default" {
  for_each = local.effective_case_stages

  project      = module.project.project_id
  location     = var.secops_instance_config.region
  instance     = var.secops_instance_config.customer_id
  display_name = each.value.display_name
  order        = each.value.order
}
