# Copyright 2026 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     https://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# tfdoc:file:description Module outputs.

output "alert_policy_ids" {
  description = "Map of created Cloud Monitoring alert policy resource names."
  value = {
    for k, v in {
      secops_ingestion              = try(google_monitoring_alert_policy.secops_ingestion_alert[0].name, null)
      ingestion_quota_rejection     = try(google_monitoring_alert_policy.ingestion_quota_rejection[0].name, null)
      secops_ingestion_quota        = try(google_monitoring_alert_policy.secops_ingestion_quota_alert[0].name, null)
      forwarder_buffer_usage        = try(google_monitoring_alert_policy.forwarder_buffer_usage[0].name, null)
      secops_forwarder_silence      = try(google_monitoring_alert_policy.secops_forwarder_silence[0].name, null)
      forwarder_log_type_silence    = try(google_monitoring_alert_policy.forwarder_log_type_silence[0].name, null)
      secops_normalized_events_drop = try(google_monitoring_alert_policy.secops_normalized_events_drop[0].name, null)
      high_latency                  = try(google_monitoring_alert_policy.high_latency_alert[0].name, null)
      high_error_rate               = try(google_monitoring_alert_policy.high_error_rate_alert[0].name, null)
      auth_failure                  = try(google_monitoring_alert_policy.auth_failure_alert[0].name, null)
    } : k => v if v != null
  }
}

output "dashboard_id" {
  description = "Resource ID of the SecOps Cloud Monitoring dashboard, if deployed."
  value       = try(google_monitoring_dashboard.secops_dashboard[0].id, null)
}

output "notification_channel_names" {
  description = "Map of created Cloud Monitoring notification channel resource names."
  value       = { for k, v in google_monitoring_notification_channel.channels : k => v.name }
}
