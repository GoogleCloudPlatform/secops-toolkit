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

# tfdoc:file:description SecOps SOAR case close definitions (optional baseline merged with user definitions).

locals {
  default_soar_case_close_definitions = (
    var.soar_baseline_config.enabled && var.soar_baseline_config.include_case_close_definitions
    ) ? {
    confirmed_phishing = {
      close_reason = "MALICIOUS"
      root_cause   = "Confirmed Phishing"
    }
    credential_compromise = {
      close_reason = "MALICIOUS"
      root_cause   = "Credential Compromise"
    }
    malware_execution = {
      close_reason = "MALICIOUS"
      root_cause   = "Malware Execution"
    }
    unauthorized_access = {
      close_reason = "MALICIOUS"
      root_cause   = "Unauthorized Access"
    }
    authorized_activity = {
      close_reason = "NOT_MALICIOUS"
      root_cause   = "Authorized Activity"
    }
    penetration_test = {
      close_reason = "NOT_MALICIOUS"
      root_cause   = "Authorized Security Test"
    }
    false_positive_tuning = {
      close_reason = "NOT_MALICIOUS"
      root_cause   = "False Positive - Rule Tuning Required"
    }
    duplicate_alert = {
      close_reason = "MAINTENANCE"
      root_cause   = "Duplicate Alert"
    }
    test_alert = {
      close_reason = "MAINTENANCE"
      root_cause   = "Test Alert"
    }
  } : {}

  effective_case_close_definitions = merge(
    local.default_soar_case_close_definitions,
    var.secops_case_close_definitions,
  )
}

resource "google_chronicle_case_close_definition" "default" {
  for_each = local.effective_case_close_definitions

  project      = module.project.project_id
  location     = var.secops_instance_config.region
  instance     = var.secops_instance_config.customer_id
  close_reason = each.value.close_reason
  root_cause   = each.value.root_cause
}
