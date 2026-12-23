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
  value = merge(
    {
      for k, v in {
        secops_ingestion               = try(google_monitoring_alert_policy.secops_ingestion_alert[0].name, null)
        ingestion_quota_rejection      = try(google_monitoring_alert_policy.ingestion_quota_rejection[0].name, null)
        secops_ingestion_quota         = try(google_monitoring_alert_policy.secops_ingestion_quota_alert[0].name, null)
        forwarder_buffer_usage         = try(google_monitoring_alert_policy.forwarder_buffer_usage[0].name, null)
        secops_forwarder_silence       = try(google_monitoring_alert_policy.secops_forwarder_silence[0].name, null)
        forwarder_log_type_silence     = try(google_monitoring_alert_policy.forwarder_log_type_silence[0].name, null)
        secops_normalized_events_drop  = try(google_monitoring_alert_policy.secops_normalized_events_drop[0].name, null)
        high_latency                   = try(google_monitoring_alert_policy.high_latency_alert[0].name, null)
        high_error_rate                = try(google_monitoring_alert_policy.high_error_rate_alert[0].name, null)
        auth_failure                   = try(google_monitoring_alert_policy.auth_failure_alert[0].name, null)
        cmek_instance_unhealthy        = try(google_monitoring_alert_policy.cmek_instance_unhealthy[0].name, null)
        outofband_feed_unhealthy       = try(google_monitoring_alert_policy.outofband_feed_unhealthy[0].name, null)
        https_push_feed_unhealthy      = try(google_monitoring_alert_policy.https_push_feed_unhealthy[0].name, null)
        azure_event_hub_unhealthy      = try(google_monitoring_alert_policy.azure_event_hub_unhealthy[0].name, null)
        native_gcp_ingestion_unhealthy = try(google_monitoring_alert_policy.native_gcp_ingestion_unhealthy[0].name, null)
        native_workspace_unhealthy     = try(google_monitoring_alert_policy.native_workspace_unhealthy[0].name, null)
        ingestion_source_unhealthy     = try(google_monitoring_alert_policy.ingestion_source_unhealthy[0].name, null)
        outofband_backlog_growing      = try(google_monitoring_alert_policy.outofband_backlog_growing[0].name, null)
        normalizer_unhealthy           = try(google_monitoring_alert_policy.normalizer_unhealthy[0].name, null)
        parser_failure_rate            = try(google_monitoring_alert_policy.parser_failure_rate[0].name, null)
        event_validation_failure_rate  = try(google_monitoring_alert_policy.event_validation_failure_rate[0].name, null)
        agent_exporter_refused         = try(google_monitoring_alert_policy.agent_exporter_refused[0].name, null)
        agent_exporter_queue_high      = try(google_monitoring_alert_policy.agent_exporter_queue_high[0].name, null)
        agent_silence                  = try(google_monitoring_alert_policy.agent_silence[0].name, null)
        pipeline_high_latency          = try(google_monitoring_alert_policy.pipeline_high_latency[0].name, null)
        pipeline_drop_rate             = try(google_monitoring_alert_policy.pipeline_drop_rate[0].name, null)
        forwarder_log_drops            = try(google_monitoring_alert_policy.forwarder_log_drops[0].name, null)
        forwarder_heartbeat_stale      = try(google_monitoring_alert_policy.forwarder_heartbeat_stale[0].name, null)
        forwarder_resource_high        = try(google_monitoring_alert_policy.forwarder_resource_high[0].name, null)
        api_quota_exceeded             = try(google_monitoring_alert_policy.api_quota_exceeded[0].name, null)
        api_429_rate                   = try(google_monitoring_alert_policy.api_429_rate[0].name, null)
        rule_execution_limited         = try(google_monitoring_alert_policy.rule_execution_limited[0].name, null)
        rule_execution_paused          = try(google_monitoring_alert_policy.rule_execution_paused[0].name, null)
        rule_execution_state_metric    = try(google_monitoring_alert_policy.rule_execution_state_metric[0].name, null)
        rule_deleted_or_disabled       = try(google_monitoring_alert_policy.rule_deleted_or_disabled[0].name, null)
        feed_or_parser_deleted         = try(google_monitoring_alert_policy.feed_or_parser_deleted[0].name, null)
        datarbac_scope_changed         = try(google_monitoring_alert_policy.datarbac_scope_changed[0].name, null)
        project_iam_policy_changed     = try(google_monitoring_alert_policy.project_iam_policy_changed[0].name, null)
        kms_key_disabled_or_destroyed  = try(google_monitoring_alert_policy.kms_key_disabled_or_destroyed[0].name, null)
        vpc_sc_or_permission_denied    = try(google_monitoring_alert_policy.vpc_sc_or_permission_denied[0].name, null)
        feed_activity_errors           = try(google_monitoring_alert_policy.feed_activity_errors[0].name, null)
        soar_errors                    = try(google_monitoring_alert_policy.soar_errors[0].name, null)
        soar_etl_errors                = try(google_monitoring_alert_policy.soar_etl_errors[0].name, null)
      } : k => v if v != null
    },
    { for k, v in google_monitoring_alert_policy.ha_cluster_silence : "ha_cluster_silence_${k}" => v.name },
    { for k, v in google_monitoring_alert_policy.silent_hosts : "silent_hosts_${k}" => v.name },
  )
}

output "dashboard_id" {
  description = "Resource ID of the SecOps Ingestion, Feeds, and Health dashboard, if deployed."
  value       = try(google_monitoring_dashboard.secops_dashboard[0].id, null)
}

output "dashboard_ids" {
  description = "Map of deployed Cloud Monitoring dashboard resource IDs."
  value = {
    for k, v in {
      ingestion = try(google_monitoring_dashboard.secops_dashboard[0].id, null)
      platform  = try(google_monitoring_dashboard.secops_platform_dashboard[0].id, null)
    } : k => v if v != null
  }
}

output "logging_metric_ids" {
  description = "Map of created user-defined Cloud Logging metric IDs."
  value = {
    for k, v in {
      rule_execution_state = try(google_logging_metric.rule_execution_state[0].id, null)
      permission_denied    = try(google_logging_metric.permission_denied[0].id, null)
      feed_activity_errors = try(google_logging_metric.feed_activity_errors[0].id, null)
      soar_errors          = try(google_logging_metric.soar_errors[0].id, null)
    } : k => v if v != null
  }
}

output "notification_channel_names" {
  description = "Map of created Cloud Monitoring notification channel resource names (both legacy list-based and map-keyed)."
  value = merge(
    { for k, v in google_monitoring_notification_channel.channels : k => v.name },
    { for k, v in google_monitoring_notification_channel.named_channels : k => v.name },
  )
}

output "platform_dashboard_id" {
  description = "Resource ID of the SecOps API, Rules, and Platform Health dashboard, if deployed."
  value       = try(google_monitoring_dashboard.secops_platform_dashboard[0].id, null)
}

output "uses_logging" {
  description = "Whether at least one Cloud Logging-based alert or metric is enabled."
  value       = local.uses_logging
}
