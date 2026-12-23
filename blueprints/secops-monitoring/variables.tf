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

# tfdoc:file:description Module variables.

variable "alerting_config" {
  description = "Configuration for individual Cloud Monitoring and Cloud Logging alert policies. Every policy supports enabled (create/omit resource) and notifications_enabled (enable/disable policy evaluation, defaulting to false)."
  type = object({
    # --------------------------------------------------------------------------
    # Existing core policies (resource addresses preserved)
    # --------------------------------------------------------------------------
    secops_ingestion = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 80)
      duration              = optional(string, "600s")
      quota_type            = optional(string)
      severity              = optional(string, "WARNING")
      priority              = optional(string, "high")
      notification_channels = optional(list(string), [])
    }), {})
    ingestion_quota_rejection = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      duration              = optional(string, "300s")
      quota_types           = optional(list(string), [])
      severity              = optional(string, "CRITICAL")
      priority              = optional(string, "high")
      notification_channels = optional(list(string), [])
    }), {})
    secops_ingestion_quota = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      yearly_quota_tb       = optional(number, 1)
      quota_unit            = optional(string, "TiB")
      severity              = optional(string, "WARNING")
      priority              = optional(string, "high")
      notification_channels = optional(list(string), [])
    }), {})
    forwarder_buffer_usage = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 80)
      input_types           = optional(list(string), [])
      buffer_types          = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "low")
      notification_channels = optional(list(string), [])
    }), {})
    secops_forwarder_silence = optional(object({
      enabled                       = optional(bool, true)
      notifications_enabled         = optional(bool, false)
      duration                      = optional(string, "3600s")
      alignment_period              = optional(string, "300s")
      exclude_special_collector_ids = optional(bool, true)
      excluded_collector_ids        = optional(list(string), [])
      included_collector_ids        = optional(list(string), [])
      severity                      = optional(string, "WARNING")
      priority                      = optional(string, "medium")
      notification_channels         = optional(list(string), [])
    }), {})
    forwarder_log_type_silence = optional(object({
      enabled                       = optional(bool, true)
      notifications_enabled         = optional(bool, false)
      duration                      = optional(string, "3600s")
      alignment_period              = optional(string, "300s")
      exclude_special_collector_ids = optional(bool, true)
      excluded_collector_ids        = optional(list(string), [])
      excluded_log_types            = optional(list(string), [])
      included_log_types            = optional(list(string), [])
      severity                      = optional(string, "WARNING")
      priority                      = optional(string, "low")
      notification_channels         = optional(list(string), [])
    }), {})
    secops_normalized_events_drop = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 50)
      duration              = optional(string, "3600s")
      evaluation_interval   = optional(string, "900s")
      min_raw_logs          = optional(number, 100)
      excluded_log_types    = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    high_latency = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 2)
      duration              = optional(string, "300s")
      group_by_method       = optional(bool, true)
      excluded_methods      = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "low")
      notification_channels = optional(list(string), [])
    }), {})
    high_error_rate = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 0.1)
      duration              = optional(string, "300s")
      group_by_method       = optional(bool, true)
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    auth_failure = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 0.1)
      duration              = optional(string, "300s")
      alignment_period      = optional(string, "60s")
      group_by_method       = optional(bool, true)
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})

    # --------------------------------------------------------------------------
    # Tier 1 — Native Cloud Monitoring metrics
    # --------------------------------------------------------------------------
    cmek_instance_unhealthy = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      duration              = optional(string, "300s")
      severity              = optional(string, "CRITICAL")
      priority              = optional(string, "high")
      notification_channels = optional(list(string), [])
    }), {})
    outofband_feed_unhealthy = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      duration              = optional(string, "1800s")
      states                = optional(list(string), [])
      excluded_feed_names   = optional(list(string), [])
      excluded_log_types    = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    https_push_feed_unhealthy = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      duration              = optional(string, "1800s")
      states                = optional(list(string), [])
      excluded_feed_names   = optional(list(string), [])
      excluded_log_types    = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    azure_event_hub_unhealthy = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      duration              = optional(string, "1800s")
      states                = optional(list(string), [])
      excluded_feed_names   = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    native_gcp_ingestion_unhealthy = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      duration              = optional(string, "1800s")
      states                = optional(list(string), [])
      excluded_log_types    = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    native_workspace_unhealthy = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      duration              = optional(string, "1800s")
      states                = optional(list(string), [])
      excluded_log_types    = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    ingestion_source_unhealthy = optional(object({
      enabled               = optional(bool, false)
      notifications_enabled = optional(bool, false)
      duration              = optional(string, "1800s")
      states                = optional(list(string), [])
      excluded_log_types    = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "low")
      notification_channels = optional(list(string), [])
    }), {})
    outofband_backlog_growing = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      file_count_threshold  = optional(number, 0)
      duration              = optional(string, "3600s")
      excluded_feed_names   = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "low")
      notification_channels = optional(list(string), [])
    }), {})
    normalizer_unhealthy = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      duration              = optional(string, "1800s")
      states                = optional(list(string), [])
      excluded_log_types    = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    parser_failure_rate = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 5)
      min_logs              = optional(number, 100)
      duration              = optional(string, "1800s")
      evaluation_interval   = optional(string, "300s")
      excluded_log_types    = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    event_validation_failure_rate = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 5)
      min_events            = optional(number, 100)
      duration              = optional(string, "1800s")
      evaluation_interval   = optional(string, "300s")
      excluded_log_types    = optional(list(string), [])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    agent_exporter_refused = optional(object({
      enabled                = optional(bool, true)
      notifications_enabled  = optional(bool, false)
      duration               = optional(string, "300s")
      excluded_collector_ids = optional(list(string), [])
      severity               = optional(string, "WARNING")
      priority               = optional(string, "medium")
      notification_channels  = optional(list(string), [])
    }), {})
    agent_exporter_queue_high = optional(object({
      enabled                = optional(bool, true)
      notifications_enabled  = optional(bool, false)
      threshold              = optional(number, 80)
      duration               = optional(string, "900s")
      excluded_collector_ids = optional(list(string), [])
      severity               = optional(string, "WARNING")
      priority               = optional(string, "low")
      notification_channels  = optional(list(string), [])
    }), {})
    agent_silence = optional(object({
      enabled                = optional(bool, true)
      notifications_enabled  = optional(bool, false)
      duration               = optional(string, "3600s")
      alignment_period       = optional(string, "300s")
      excluded_collector_ids = optional(list(string), [])
      included_collector_ids = optional(list(string), [])
      severity               = optional(string, "WARNING")
      priority               = optional(string, "medium")
      notification_channels  = optional(list(string), [])
    }), {})
    pipeline_high_latency = optional(object({
      enabled               = optional(bool, false)
      notifications_enabled = optional(bool, false)
      threshold_ms          = optional(number, 5000)
      duration              = optional(string, "600s")
      severity              = optional(string, "WARNING")
      priority              = optional(string, "low")
      notification_channels = optional(list(string), [])
    }), {})
    pipeline_drop_rate = optional(object({
      enabled               = optional(bool, false)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 90)
      min_logs              = optional(number, 100)
      duration              = optional(string, "1800s")
      severity              = optional(string, "WARNING")
      priority              = optional(string, "low")
      notification_channels = optional(list(string), [])
    }), {})
    forwarder_log_drops = optional(object({
      enabled                = optional(bool, false)
      notifications_enabled  = optional(bool, false)
      duration               = optional(string, "300s")
      excluded_reasons       = optional(list(string), ["regex"])
      excluded_collector_ids = optional(list(string), [])
      severity               = optional(string, "WARNING")
      priority               = optional(string, "low")
      notification_channels  = optional(list(string), [])
    }), {})
    forwarder_heartbeat_stale = optional(object({
      enabled                = optional(bool, false)
      notifications_enabled  = optional(bool, false)
      max_age_seconds        = optional(number, 1800)
      duration               = optional(string, "300s")
      excluded_collector_ids = optional(list(string), [])
      severity               = optional(string, "WARNING")
      priority               = optional(string, "low")
      notification_channels  = optional(list(string), [])
    }), {})
    forwarder_resource_high = optional(object({
      enabled                = optional(bool, false)
      notifications_enabled  = optional(bool, false)
      cpu_threshold          = optional(number, 85)
      memory_threshold       = optional(number, 85)
      disk_threshold         = optional(number, 85)
      duration               = optional(string, "900s")
      excluded_collector_ids = optional(list(string), [])
      severity               = optional(string, "WARNING")
      priority               = optional(string, "low")
      notification_channels  = optional(list(string), [])
    }), {})
    api_quota_exceeded = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      duration              = optional(string, "60s")
      severity              = optional(string, "ERROR")
      priority              = optional(string, "high")
      notification_channels = optional(list(string), [])
    }), {})
    api_429_rate = optional(object({
      enabled               = optional(bool, true)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 1)
      duration              = optional(string, "300s")
      group_by_method       = optional(bool, true)
      severity              = optional(string, "WARNING")
      priority              = optional(string, "low")
      notification_channels = optional(list(string), [])
    }), {})
    ha_cluster_silence = optional(map(object({
      ingestion_sources     = list(string)
      duration              = optional(string, "300s")
      alignment_period      = optional(string, "300s")
      notifications_enabled = optional(bool, false)
      severity              = optional(string, "CRITICAL")
      priority              = optional(string, "high")
      notification_channels = optional(list(string), [])
    })), {})
    silent_hosts = optional(map(object({
      ingestion_sources     = list(string)
      duration              = optional(string, "3600s")
      alignment_period      = optional(string, "300s")
      notifications_enabled = optional(bool, false)
      severity              = optional(string, "WARNING")
      priority              = optional(string, "low")
      notification_channels = optional(list(string), [])
    })), {})

    # --------------------------------------------------------------------------
    # Tier 2 — Cloud Logging (audit logs and opt-in Preview operational logs)
    # --------------------------------------------------------------------------
    rule_execution_state = optional(object({
      enabled                       = optional(bool, true)
      notifications_enabled         = optional(bool, false)
      limited_notifications_enabled = optional(bool)
      paused_notifications_enabled  = optional(bool)
      mode                          = optional(string, "log_alert")
      notification_rate_limit       = optional(string, "300s")
      metric_threshold              = optional(number, 0)
      metric_alignment_period       = optional(string, "300s")
      limited_severity              = optional(string, "WARNING")
      paused_severity               = optional(string, "CRITICAL")
      limited_priority              = optional(string, "high")
      paused_priority               = optional(string, "high")
      limited_channels              = optional(list(string), [])
      paused_channels               = optional(list(string), [])
      notification_channels         = optional(list(string), [])
    }), {})
    rule_deleted_or_disabled = optional(object({
      enabled                 = optional(bool, true)
      notifications_enabled   = optional(bool, false)
      exempted_principals     = optional(list(string), [])
      notification_rate_limit = optional(string, "300s")
      severity                = optional(string, "WARNING")
      priority                = optional(string, "medium")
      notification_channels   = optional(list(string), [])
    }), {})
    feed_or_parser_deleted = optional(object({
      enabled                 = optional(bool, false)
      notifications_enabled   = optional(bool, false)
      exempted_principals     = optional(list(string), [])
      notification_rate_limit = optional(string, "300s")
      severity                = optional(string, "WARNING")
      priority                = optional(string, "medium")
      notification_channels   = optional(list(string), [])
    }), {})
    datarbac_scope_changed = optional(object({
      enabled                 = optional(bool, false)
      notifications_enabled   = optional(bool, false)
      exempted_principals     = optional(list(string), [])
      notification_rate_limit = optional(string, "300s")
      severity                = optional(string, "WARNING")
      priority                = optional(string, "medium")
      notification_channels   = optional(list(string), [])
    }), {})
    project_iam_policy_changed = optional(object({
      enabled                 = optional(bool, true)
      notifications_enabled   = optional(bool, false)
      exempted_principals     = optional(list(string), [])
      notification_rate_limit = optional(string, "300s")
      severity                = optional(string, "WARNING")
      priority                = optional(string, "medium")
      notification_channels   = optional(list(string), [])
    }), {})
    kms_key_disabled_or_destroyed = optional(object({
      enabled                 = optional(bool, false)
      notifications_enabled   = optional(bool, false)
      notification_rate_limit = optional(string, "300s")
      severity                = optional(string, "CRITICAL")
      priority                = optional(string, "high")
      notification_channels   = optional(list(string), [])
    }), {})
    vpc_sc_or_permission_denied = optional(object({
      enabled               = optional(bool, false)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 10)
      alignment_period      = optional(string, "300s")
      duration              = optional(string, "300s")
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    feed_activity_errors = optional(object({
      enabled               = optional(bool, false)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 5)
      alignment_period      = optional(string, "300s")
      duration              = optional(string, "300s")
      include_sts           = optional(bool, true)
      bucket_name           = optional(string)
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    soar_errors = optional(object({
      enabled               = optional(bool, false)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 10)
      alignment_period      = optional(string, "300s")
      duration              = optional(string, "300s")
      containers            = optional(list(string), ["playbook", "python"])
      severity              = optional(string, "WARNING")
      priority              = optional(string, "medium")
      notification_channels = optional(list(string), [])
    }), {})
    soar_etl_errors = optional(object({
      enabled               = optional(bool, false)
      notifications_enabled = optional(bool, false)
      threshold             = optional(number, 5)
      alignment_period      = optional(string, "300s")
      duration              = optional(string, "300s")
      severity              = optional(string, "ERROR")
      priority              = optional(string, "high")
      notification_channels = optional(list(string), [])
    }), {})
  })
  nullable = false
  default  = {}

  validation {
    condition     = contains(["TB", "TiB"], var.alerting_config.secops_ingestion_quota.quota_unit)
    error_message = "alerting_config.secops_ingestion_quota.quota_unit must be TB (decimal, 10^12 bytes) or TiB (binary, 1024^4 bytes)."
  }

  validation {
    condition = (
      var.alerting_config.secops_ingestion.quota_type == null ||
      contains(["SHORT_TERM", "LONG_TERM", "SHORT_TERM_DATA_RATE", "LONG_TERM_DAILY_LIMIT"], var.alerting_config.secops_ingestion.quota_type)
    )
    error_message = "alerting_config.secops_ingestion.quota_type must be SHORT_TERM_DATA_RATE, LONG_TERM_DAILY_LIMIT, SHORT_TERM, LONG_TERM, or null."
  }

  validation {
    condition = alltrue([
      for qt in var.alerting_config.ingestion_quota_rejection.quota_types :
      contains(["SHORT_TERM_DATA_RATE", "LONG_TERM_DAILY_LIMIT"], qt)
    ])
    error_message = "alerting_config.ingestion_quota_rejection.quota_types values must be SHORT_TERM_DATA_RATE or LONG_TERM_DAILY_LIMIT."
  }

  validation {
    condition     = contains(["log_alert", "metric", "both"], var.alerting_config.rule_execution_state.mode)
    error_message = "alerting_config.rule_execution_state.mode must be log_alert, metric, or both."
  }

  validation {
    condition = alltrue([
      for s in concat(
        [
          var.alerting_config.secops_ingestion.severity,
          var.alerting_config.ingestion_quota_rejection.severity,
          var.alerting_config.secops_ingestion_quota.severity,
          var.alerting_config.forwarder_buffer_usage.severity,
          var.alerting_config.secops_forwarder_silence.severity,
          var.alerting_config.forwarder_log_type_silence.severity,
          var.alerting_config.secops_normalized_events_drop.severity,
          var.alerting_config.high_latency.severity,
          var.alerting_config.high_error_rate.severity,
          var.alerting_config.auth_failure.severity,
          var.alerting_config.cmek_instance_unhealthy.severity,
          var.alerting_config.outofband_feed_unhealthy.severity,
          var.alerting_config.https_push_feed_unhealthy.severity,
          var.alerting_config.azure_event_hub_unhealthy.severity,
          var.alerting_config.native_gcp_ingestion_unhealthy.severity,
          var.alerting_config.native_workspace_unhealthy.severity,
          var.alerting_config.ingestion_source_unhealthy.severity,
          var.alerting_config.outofband_backlog_growing.severity,
          var.alerting_config.normalizer_unhealthy.severity,
          var.alerting_config.parser_failure_rate.severity,
          var.alerting_config.event_validation_failure_rate.severity,
          var.alerting_config.agent_exporter_refused.severity,
          var.alerting_config.agent_exporter_queue_high.severity,
          var.alerting_config.agent_silence.severity,
          var.alerting_config.pipeline_high_latency.severity,
          var.alerting_config.pipeline_drop_rate.severity,
          var.alerting_config.forwarder_log_drops.severity,
          var.alerting_config.forwarder_heartbeat_stale.severity,
          var.alerting_config.forwarder_resource_high.severity,
          var.alerting_config.api_quota_exceeded.severity,
          var.alerting_config.api_429_rate.severity,
          var.alerting_config.rule_execution_state.limited_severity,
          var.alerting_config.rule_execution_state.paused_severity,
          var.alerting_config.rule_deleted_or_disabled.severity,
          var.alerting_config.feed_or_parser_deleted.severity,
          var.alerting_config.datarbac_scope_changed.severity,
          var.alerting_config.project_iam_policy_changed.severity,
          var.alerting_config.kms_key_disabled_or_destroyed.severity,
          var.alerting_config.vpc_sc_or_permission_denied.severity,
          var.alerting_config.feed_activity_errors.severity,
          var.alerting_config.soar_errors.severity,
          var.alerting_config.soar_etl_errors.severity,
        ],
        [for _, c in var.alerting_config.ha_cluster_silence : c.severity],
        [for _, h in var.alerting_config.silent_hosts : h.severity],
      ) : contains(["CRITICAL", "ERROR", "WARNING"], s)
    ])
    error_message = "Every alert severity must be CRITICAL, ERROR, or WARNING."
  }

  validation {
    condition = alltrue([
      for p in concat(
        [
          var.alerting_config.agent_exporter_queue_high.priority,
          var.alerting_config.agent_exporter_refused.priority,
          var.alerting_config.agent_silence.priority,
          var.alerting_config.api_429_rate.priority,
          var.alerting_config.api_quota_exceeded.priority,
          var.alerting_config.auth_failure.priority,
          var.alerting_config.azure_event_hub_unhealthy.priority,
          var.alerting_config.cmek_instance_unhealthy.priority,
          var.alerting_config.datarbac_scope_changed.priority,
          var.alerting_config.event_validation_failure_rate.priority,
          var.alerting_config.feed_activity_errors.priority,
          var.alerting_config.feed_or_parser_deleted.priority,
          var.alerting_config.forwarder_buffer_usage.priority,
          var.alerting_config.forwarder_heartbeat_stale.priority,
          var.alerting_config.forwarder_log_drops.priority,
          var.alerting_config.forwarder_log_type_silence.priority,
          var.alerting_config.forwarder_resource_high.priority,
          var.alerting_config.high_error_rate.priority,
          var.alerting_config.high_latency.priority,
          var.alerting_config.https_push_feed_unhealthy.priority,
          var.alerting_config.ingestion_quota_rejection.priority,
          var.alerting_config.ingestion_source_unhealthy.priority,
          var.alerting_config.kms_key_disabled_or_destroyed.priority,
          var.alerting_config.native_gcp_ingestion_unhealthy.priority,
          var.alerting_config.native_workspace_unhealthy.priority,
          var.alerting_config.normalizer_unhealthy.priority,
          var.alerting_config.outofband_backlog_growing.priority,
          var.alerting_config.outofband_feed_unhealthy.priority,
          var.alerting_config.parser_failure_rate.priority,
          var.alerting_config.pipeline_drop_rate.priority,
          var.alerting_config.pipeline_high_latency.priority,
          var.alerting_config.project_iam_policy_changed.priority,
          var.alerting_config.rule_deleted_or_disabled.priority,
          var.alerting_config.secops_forwarder_silence.priority,
          var.alerting_config.secops_ingestion.priority,
          var.alerting_config.secops_ingestion_quota.priority,
          var.alerting_config.secops_normalized_events_drop.priority,
          var.alerting_config.soar_errors.priority,
          var.alerting_config.soar_etl_errors.priority,
          var.alerting_config.vpc_sc_or_permission_denied.priority,
          var.alerting_config.rule_execution_state.limited_priority,
          var.alerting_config.rule_execution_state.paused_priority,
        ],
        [for _, c in var.alerting_config.ha_cluster_silence : c.priority],
        [for _, h in var.alerting_config.silent_hosts : h.priority],
      ) : contains(["high", "medium", "low"], p)
    ])
    error_message = "Every alert priority must be high, medium, or low."
  }

  validation {
    condition = alltrue([
      for _, c in merge(var.alerting_config.ha_cluster_silence, var.alerting_config.silent_hosts) :
      length(c.ingestion_sources) > 0
    ])
    error_message = "Each ha_cluster_silence and silent_hosts entry must specify at least one ingestion_source."
  }

  validation {
    condition = (
      length(var.alerting_config.soar_errors.containers) > 0 &&
      alltrue([
        for c in var.alerting_config.soar_errors.containers :
        contains(["playbook", "python", "etl"], c)
      ])
    )
    error_message = "alerting_config.soar_errors.containers must be non-empty and contain only playbook, python, or etl."
  }

  validation {
    condition     = !(length(var.alerting_config.secops_forwarder_silence.included_collector_ids) > 0 && length(var.alerting_config.secops_forwarder_silence.excluded_collector_ids) > 0)
    error_message = "Specify either included_collector_ids or excluded_collector_ids for secops_forwarder_silence, not both."
  }

  validation {
    condition     = !(length(var.alerting_config.agent_silence.included_collector_ids) > 0 && length(var.alerting_config.agent_silence.excluded_collector_ids) > 0)
    error_message = "Specify either included_collector_ids or excluded_collector_ids for agent_silence, not both."
  }

  validation {
    condition = (
      var.alerting_config.feed_activity_errors.bucket_name == null ||
      can(regex("^projects/[^/]+/locations/[^/]+/buckets/[^/]+$", var.alerting_config.feed_activity_errors.bucket_name))
    )
    error_message = "alerting_config.feed_activity_errors.bucket_name must match projects/<project>/locations/<location>/buckets/<bucket> or be null."
  }

  validation {
    condition     = !(length(var.alerting_config.forwarder_log_type_silence.included_log_types) > 0 && length(var.alerting_config.forwarder_log_type_silence.excluded_log_types) > 0)
    error_message = "Specify either included_log_types or excluded_log_types for forwarder_log_type_silence, not both."
  }
}

variable "monitoring_config" {
  description = "Configuration for Cloud Monitoring dashboards, notification channels, routing, and shared alert-strategy defaults."
  type = object({
    deploy_dashboard          = optional(bool, true)
    deploy_platform_dashboard = optional(bool, true)
    default_auto_close        = optional(string, "604800s")
    default_notification_prompts = optional(list(string), [
      "OPENED",
      "CLOSED",
    ])
    notification_channels = optional(list(object({
      display_name = string
      type         = string
      labels       = optional(map(string), {})
      enabled      = optional(bool, true)
      sensitive_labels = optional(object({
        auth_token  = optional(string)
        password    = optional(string)
        service_key = optional(string)
      }))
    })), [])
    notification_channels_by_key = optional(map(object({
      display_name = string
      type         = string
      labels       = optional(map(string), {})
      enabled      = optional(bool, true)
      sensitive_labels = optional(object({
        auth_token  = optional(string)
        password    = optional(string)
        service_key = optional(string)
      }))
    })), {})
    existing_notification_channels = optional(list(string), [])
    channel_routing = optional(object({
      by_domain   = optional(map(list(string)), {})
      by_priority = optional(map(list(string)), {})
      by_severity = optional(map(list(string)), {})
      default     = optional(list(string), [])
    }), {})
  })
  nullable = false
  default  = {}

  validation {
    condition = (
      length(var.monitoring_config.default_notification_prompts) > 0 &&
      contains(var.monitoring_config.default_notification_prompts, "OPENED") &&
      alltrue([
        for p in var.monitoring_config.default_notification_prompts :
        contains(["OPENED", "CLOSED"], p)
      ])
    )
    error_message = "monitoring_config.default_notification_prompts must be [\"OPENED\"] or [\"OPENED\", \"CLOSED\"]."
  }

  validation {
    condition = alltrue([
      for k in keys(var.monitoring_config.channel_routing.by_severity) :
      contains(["critical", "error", "warning"], k)
    ])
    error_message = "monitoring_config.channel_routing.by_severity keys must be critical, error, or warning."
  }

  validation {
    condition = alltrue([
      for k in keys(var.monitoring_config.channel_routing.by_priority) :
      contains(["high", "medium", "low"], k)
    ])
    error_message = "monitoring_config.channel_routing.by_priority keys must be high, medium, or low."
  }

  validation {
    condition = alltrue([
      for k in keys(var.monitoring_config.channel_routing.by_domain) :
      contains([
        "ingestion",
        "feeds",
        "normalization",
        "agents",
        "pipelines",
        "forwarders",
        "compliance",
        "api",
        "rules",
        "governance",
        "soar",
      ], k)
    ])
    error_message = "monitoring_config.channel_routing.by_domain keys must be valid alert domains."
  }

  validation {
    condition = alltrue([
      for ref in flatten(concat(
        values(var.monitoring_config.channel_routing.by_domain),
        values(var.monitoring_config.channel_routing.by_priority),
        values(var.monitoring_config.channel_routing.by_severity),
        [var.monitoring_config.channel_routing.default],
      )) :
      startswith(ref, "projects/") || (
        contains(keys(var.monitoring_config.notification_channels_by_key), ref) &&
        coalesce(var.monitoring_config.notification_channels_by_key[ref].enabled, true)
      )
    ])
    error_message = "Every channel reference in monitoring_config.channel_routing must match an enabled key in notification_channels_by_key or be a full projects/.../notificationChannels/... resource name."
  }

  validation {
    condition = alltrue([
      for ref in var.monitoring_config.existing_notification_channels :
      can(regex("^projects/[^/]+/notificationChannels/[^/]+$", ref))
    ])
    error_message = "Each entry in monitoring_config.existing_notification_channels must match projects/<project>/notificationChannels/<id>."
  }
}

variable "project_id" {
  description = "The ID of the project where resources will be deployed."
  type        = string
}
