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

# tfdoc:file:description Cloud Monitoring dashboards (ingestion and platform health).

# Preserves the existing resource address for backwards compatibility.
resource "google_monitoring_dashboard" "secops_dashboard" {
  count   = local.mc.deploy_dashboard ? 1 : 0
  project = var.project_id
  dashboard_json = templatefile("${path.module}/dashboards/ingestion_health.json.tftpl", {
    bytes_per_gb_unit               = local.bytes_per_gb_unit
    daily_gb_unit_label             = local.daily_gb_unit_label
    daily_threshold_gb              = local.daily_threshold_gb
    daily_threshold_gb_num          = local.daily_threshold_bytes / local.bytes_per_gb_unit
    secops_ingestion_quota_selector = local.secops_ingestion_quota_selector
  })
}

resource "google_monitoring_dashboard" "secops_platform_dashboard" {
  count   = local.mc.deploy_platform_dashboard ? 1 : 0
  project = var.project_id
  dashboard_json = templatefile("${path.module}/dashboards/platform_health.json.tftpl", {
    project_id                  = var.project_id
    rule_state_metric_enabled   = local.rule_state_metric_enabled
    soar_metric_enabled         = local.soar_metric_enabled
    feed_activity_metric_active = local.ac.feed_activity_errors.enabled
  })
}
