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

# tfdoc:file:description SecOps SOAR case tag definitions (optional baseline merged with user definitions).

locals {
  default_soar_case_tags = (
    var.soar_baseline_config.enabled && var.soar_baseline_config.include_case_tags
    ) ? {
    cloud_iam = {
      display_name      = "Cloud-IAM"
      can_be_case_title = false
      comparison_type   = "CONTAIN"
      match_criteria    = "BY_PRODUCT"
      priority          = 80
      value             = "IAM"
      property_name     = null
    }
    phishing = {
      display_name      = "Phishing"
      can_be_case_title = false
      comparison_type   = "CONTAIN"
      match_criteria    = "BY_RULE_GENERATOR"
      priority          = 60
      value             = "Phishing"
      property_name     = null
    }
  } : {}

  effective_case_tags = merge(local.default_soar_case_tags, var.secops_case_tags)
}

resource "google_chronicle_case_tag_definition" "default" {
  for_each = local.effective_case_tags

  project           = module.project.project_id
  location          = var.secops_instance_config.region
  instance          = var.secops_instance_config.customer_id
  display_name      = each.value.display_name
  can_be_case_title = each.value.can_be_case_title
  comparison_type   = each.value.comparison_type
  match_criteria    = each.value.match_criteria
  priority          = each.value.priority
  value             = each.value.value
  property_name     = each.value.property_name
}
