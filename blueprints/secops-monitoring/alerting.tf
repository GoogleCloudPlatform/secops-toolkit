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

# tfdoc:file:description Core Cloud Monitoring alert policies (resource addresses preserved).

# ------------------------------------------------------------------------------
# Alerting Policies - Ingestion
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "secops_ingestion_alert" {
  count                 = local.ac.secops_ingestion.enabled ? 1 : 0
  enabled               = local.ac.secops_ingestion.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Ingestion Rate close to ingestion limit."
  combiner              = "OR"
  severity              = local.ac.secops_ingestion.severity
  notification_channels = local.resolved_channels.secops_ingestion
  user_labels = {
    service  = "secops"
    domain   = "ingestion"
    severity = lower(local.ac.secops_ingestion.severity)
    priority = lower(local.ac.secops_ingestion.priority)
  }

  conditions {
    display_name = "SecOps ingestion is over ${local.ac.secops_ingestion.threshold}% of the quota"
    condition_prometheus_query_language {
      query               = "100 * sum(rate(chronicle_googleapis_com:ingestion_log_bytes_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[10m])) / min(min_over_time(chronicle_googleapis_com:ingestion_quota_limit{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.secops_ingestion_quota_selector}}[1h])) > ${local.ac.secops_ingestion.threshold}"
      duration            = local.ac.secops_ingestion.duration
      evaluation_interval = "60s"
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "The SecOps data ingestion rate has exceeded ${local.ac.secops_ingestion.threshold}% of the provisioned burst quota for ${local.ac.secops_ingestion.duration}. Investigate noisy log sources or request a quota increase to prevent ingestion throttling. Note: `chronicle.googleapis.com/Collector` metrics have up to 12 minutes of visibility delay after sampling."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "ingestion_quota_rejection" {
  count                 = local.ac.ingestion_quota_rejection.enabled ? 1 : 0
  enabled               = local.ac.ingestion_quota_rejection.notifications_enabled
  project               = var.project_id
  display_name          = "Ingestion Quota Rejection Alert Policy"
  combiner              = "OR"
  severity              = local.ac.ingestion_quota_rejection.severity
  notification_channels = local.resolved_channels.ingestion_quota_rejection
  user_labels = {
    service  = "secops"
    domain   = "ingestion"
    severity = lower(local.ac.ingestion_quota_rejection.severity)
    priority = lower(local.ac.ingestion_quota_rejection.priority)
  }

  conditions {
    display_name = "Ingestion Quota Rejection by collector, log type, and quota type"
    condition_prometheus_query_language {
      query               = "sum by (collector_id, log_type, quota_type) (rate(chronicle_googleapis_com:ingestion_log_quota_rejected_bytes_count{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.quota_rejection_type_selector}}[5m])) > 0"
      duration            = local.ac.ingestion_quota_rejection.duration
      evaluation_interval = "60s"
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Google SecOps rejected incoming log bytes for collector `$${metric.label.collector_id}`, log type `$${metric.label.log_type}`, quota type `$${metric.label.quota_type}`. Short-term burst rejections (`SHORT_TERM_DATA_RATE`, HTTP 429) are not data loss if push senders buffer and retry; pull-based feeds buffer automatically (up to 90 days). `LONG_TERM_DAILY_LIMIT` or full sender buffers require immediate action."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "secops_ingestion_quota_alert" {
  count                 = local.ac.secops_ingestion_quota.enabled ? 1 : 0
  enabled               = local.ac.secops_ingestion_quota.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Daily Ingestion Quota Exceeded"
  combiner              = "OR"
  severity              = local.ac.secops_ingestion_quota.severity
  notification_channels = local.resolved_channels.secops_ingestion_quota
  user_labels = {
    service  = "secops"
    domain   = "ingestion"
    severity = lower(local.ac.secops_ingestion_quota.severity)
    priority = lower(local.ac.secops_ingestion_quota.priority)
  }

  conditions {
    display_name = "Daily Ingestion > Calculated Daily Quota (${local.daily_threshold_gb} ${local.daily_gb_unit_label})"
    condition_prometheus_query_language {
      query               = "sum(increase(chronicle_googleapis_com:ingestion_log_bytes_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[24h])) > ${local.daily_threshold_bytes}"
      duration            = "0s"
      evaluation_interval = "3600s"
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "The rolling 24-hour ingestion volume has exceeded the calculated daily budget of ${local.daily_threshold_gb} ${local.daily_gb_unit_label} (${local.ac.secops_ingestion_quota.yearly_quota_tb} ${local.ac.secops_ingestion_quota.quota_unit} / 365 days). Review top log types in the SecOps Ingestion, Feeds, and Health dashboard."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Alerting Policies - Legacy Forwarders (EOL Jan 1, 2027; ingestion stops Apr 1, 2027)
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "forwarder_buffer_usage" {
  count                 = local.ac.forwarder_buffer_usage.enabled ? 1 : 0
  enabled               = local.ac.forwarder_buffer_usage.notifications_enabled
  project               = var.project_id
  display_name          = "Forwarder Buffer Usage High"
  combiner              = "OR"
  severity              = local.ac.forwarder_buffer_usage.severity
  notification_channels = local.resolved_channels.forwarder_buffer_usage
  user_labels = {
    service  = "secops"
    domain   = "forwarders"
    severity = lower(local.ac.forwarder_buffer_usage.severity)
    priority = lower(local.ac.forwarder_buffer_usage.priority)
  }

  conditions {
    display_name = "Forwarder mean buffer used is more than ${local.ac.forwarder_buffer_usage.threshold}% over 1 hour window"
    condition_threshold {
      filter          = local.forwarder_buffer_filter
      duration        = "0s"
      comparison      = "COMPARISON_GT"
      threshold_value = local.ac.forwarder_buffer_usage.threshold
      aggregations {
        alignment_period     = "3600s"
        per_series_aligner   = "ALIGN_MEAN"
        cross_series_reducer = "REDUCE_MEAN"
        group_by_fields = [
          "resource.label.collector_id",
          "metric.label.input_type",
          "metric.label.buffer_type",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Legacy Google SecOps forwarder (`collector_id`: `$${resource.label.collector_id}`, `input_type`: `$${metric.label.input_type}`, `buffer_type`: `$${metric.label.buffer_type}`) exceeded ${local.ac.forwarder_buffer_usage.threshold}% mean buffer usage over 1 hour. Check forwarder connectivity, throughput, and host resources. Note: the legacy forwarder reaches EOL on January 1, 2027 (ingestion stops April 1, 2027); use `agent_exporter_queue_high` for Bindplane collection agents."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "secops_forwarder_silence" {
  count                 = local.ac.secops_forwarder_silence.enabled ? 1 : 0
  enabled               = local.ac.secops_forwarder_silence.notifications_enabled
  project               = var.project_id
  display_name          = "Detect Silent Google SecOps Forwarders"
  combiner              = "OR"
  severity              = local.ac.secops_forwarder_silence.severity
  notification_channels = local.resolved_channels.secops_forwarder_silence
  user_labels = {
    service  = "secops"
    domain   = "forwarders"
    severity = lower(local.ac.secops_forwarder_silence.severity)
    priority = lower(local.ac.secops_forwarder_silence.priority)
  }

  conditions {
    display_name = "No logs received from a SecOps forwarder for ${local.ac.secops_forwarder_silence.duration}"
    condition_absent {
      duration = local.ac.secops_forwarder_silence.duration
      filter   = local.forwarder_silence_filter
      aggregations {
        alignment_period     = local.ac.secops_forwarder_silence.alignment_period
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields = [
          "resource.label.collector_id",
        ]
      }
      trigger {
        count = 1
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Google SecOps forwarder (`collector_id`: `$${resource.label.collector_id}`) has not sent logs for ${local.ac.secops_forwarder_silence.duration} (plus ${local.ac.secops_forwarder_silence.alignment_period} alignment window). Verify collector health, credentials, and network reachability. For Bindplane collection agents, use `agent_silence`."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "forwarder_log_type_silence" {
  count                 = local.ac.forwarder_log_type_silence.enabled ? 1 : 0
  enabled               = local.ac.forwarder_log_type_silence.notifications_enabled
  project               = var.project_id
  display_name          = "Silent Chronicle Forwarder and LogType"
  combiner              = "OR"
  severity              = local.ac.forwarder_log_type_silence.severity
  notification_channels = local.resolved_channels.forwarder_log_type_silence
  user_labels = {
    service  = "secops"
    domain   = "forwarders"
    severity = lower(local.ac.forwarder_log_type_silence.severity)
    priority = lower(local.ac.forwarder_log_type_silence.priority)
  }

  conditions {
    display_name = "Chronicle forwarder and log types silent for ${local.ac.forwarder_log_type_silence.duration}"
    condition_absent {
      filter   = local.forwarder_lt_silence_filter
      duration = local.ac.forwarder_log_type_silence.duration
      aggregations {
        alignment_period     = local.ac.forwarder_log_type_silence.alignment_period
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields = [
          "resource.label.collector_id",
          "resource.label.log_type",
        ]
      }
      trigger {
        count = 1
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "No logs have been received for `collector_id` `$${resource.label.collector_id}` and `log_type` `$${resource.label.log_type}` for ${local.ac.forwarder_log_type_silence.duration} (plus ${local.ac.forwarder_log_type_silence.alignment_period} alignment window). Check the upstream log source and collector pipeline, or exclude low-frequency log types via `excluded_log_types`."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Alerting Policies - Normalized Events
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "secops_normalized_events_drop" {
  count                 = local.ac.secops_normalized_events_drop.enabled ? 1 : 0
  enabled               = local.ac.secops_normalized_events_drop.notifications_enabled
  project               = var.project_id
  display_name          = "Detect drop in normalized events per raw logs ingested in Google SecOps"
  combiner              = "OR"
  severity              = local.ac.secops_normalized_events_drop.severity
  notification_channels = local.resolved_channels.secops_normalized_events_drop
  user_labels = {
    service  = "secops"
    domain   = "normalization"
    severity = lower(local.ac.secops_normalized_events_drop.severity)
    priority = lower(local.ac.secops_normalized_events_drop.priority)
  }

  conditions {
    display_name = "Decrease in ratio between ingested raw logs and validated UDM events per log type for ${local.ac.secops_normalized_events_drop.duration}"
    condition_prometheus_query_language {
      # Uses `or (... * 0)` so a 100% parser outage (absent normalizer series) still fires.
      query               = "(100 * (sum by (log_type) (increase(chronicle_googleapis_com:ingestion_log_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.norm_drop_exclude_selector}}[1h])) - (sum by (log_type) (increase(chronicle_googleapis_com:normalizer_event_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\",state=\"validated\"${local.norm_drop_exclude_selector}}[1h])) or (sum by (log_type) (increase(chronicle_googleapis_com:ingestion_log_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.norm_drop_exclude_selector}}[1h])) * 0))) / sum by (log_type) (increase(chronicle_googleapis_com:ingestion_log_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.norm_drop_exclude_selector}}[1h])) > ${local.ac.secops_normalized_events_drop.threshold}) and (sum by (log_type) (increase(chronicle_googleapis_com:ingestion_log_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.norm_drop_exclude_selector}}[1h])) > ${local.ac.secops_normalized_events_drop.min_raw_logs})"
      duration            = local.ac.secops_normalized_events_drop.duration
      evaluation_interval = local.ac.secops_normalized_events_drop.evaluation_interval
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Validated UDM events dropped by more than ${local.ac.secops_normalized_events_drop.threshold}% relative to ingested raw logs for `log_type` `$${metric.label.log_type}` over ${local.ac.secops_normalized_events_drop.duration}. Inspect parser errors in Health Hub, `normalizer/log/record_count` and `normalizer/event/record_count` states, and recent parser or schema changes."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Alerting Policies - Chronicle APIs
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "high_latency_alert" {
  count                 = local.ac.high_latency.enabled ? 1 : 0
  enabled               = local.ac.high_latency.notifications_enabled
  project               = var.project_id
  display_name          = "Chronicle API - High p95 Latency (>${local.ac.high_latency.threshold}s)"
  combiner              = "OR"
  severity              = local.ac.high_latency.severity
  notification_channels = local.resolved_channels.high_latency
  user_labels = {
    service  = "secops"
    domain   = "api"
    severity = lower(local.ac.high_latency.severity)
    priority = lower(local.ac.high_latency.priority)
  }

  conditions {
    display_name = "Chronicle API p95 latency exceeds ${local.ac.high_latency.threshold}s"
    condition_threshold {
      filter     = local.high_latency_filter
      duration   = local.ac.high_latency.duration
      comparison = "COMPARISON_GT"
      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_DELTA"
        cross_series_reducer = "REDUCE_PERCENTILE_95"
        group_by_fields      = local.ac.high_latency.group_by_method ? ["resource.label.method"] : []
      }
      threshold_value = local.ac.high_latency.threshold
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "The 95th-percentile request latency for `chronicle.googleapis.com` (method: `$${resource.label.method}`) exceeded ${local.ac.high_latency.threshold}s for ${local.ac.high_latency.duration}. Check SecOps API health, query complexity, or exclude expected long-running methods via `excluded_methods`."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "high_error_rate_alert" {
  count                 = local.ac.high_error_rate.enabled ? 1 : 0
  enabled               = local.ac.high_error_rate.notifications_enabled
  project               = var.project_id
  display_name          = "Chronicle API - High 5xx Error Rate"
  combiner              = "OR"
  severity              = local.ac.high_error_rate.severity
  notification_channels = local.resolved_channels.high_error_rate
  user_labels = {
    service  = "secops"
    domain   = "api"
    severity = lower(local.ac.high_error_rate.severity)
    priority = lower(local.ac.high_error_rate.priority)
  }

  conditions {
    display_name = "Chronicle API 5xx rate exceeds ${local.ac.high_error_rate.threshold} req/s"
    condition_threshold {
      filter     = "resource.type=\"consumed_api\" AND resource.label.service=\"chronicle.googleapis.com\" AND metric.type=\"serviceruntime.googleapis.com/api/request_count\" AND metric.label.response_code_class=\"5xx\""
      duration   = local.ac.high_error_rate.duration
      comparison = "COMPARISON_GT"
      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_RATE"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields      = local.ac.high_error_rate.group_by_method ? ["resource.label.method"] : []
      }
      threshold_value = local.ac.high_error_rate.threshold
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Server-side 5xx errors on `chronicle.googleapis.com` (method: `$${resource.label.method}`) exceeded ${local.ac.high_error_rate.threshold} req/s for ${local.ac.high_error_rate.duration}. Check Cloud Logging for failing requests and Google Cloud Service Health."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "auth_failure_alert" {
  count                 = local.ac.auth_failure.enabled ? 1 : 0
  enabled               = local.ac.auth_failure.notifications_enabled
  project               = var.project_id
  display_name          = "Chronicle API - High Auth Failures"
  combiner              = "OR"
  severity              = local.ac.auth_failure.severity
  notification_channels = local.resolved_channels.auth_failure
  user_labels = {
    service  = "secops"
    domain   = "api"
    severity = lower(local.ac.auth_failure.severity)
    priority = lower(local.ac.auth_failure.priority)
  }

  conditions {
    display_name = "Chronicle API 401/403 rate exceeds ${local.ac.auth_failure.threshold} req/s"
    condition_threshold {
      filter     = "resource.type=\"consumed_api\" AND resource.label.service=\"chronicle.googleapis.com\" AND metric.type=\"serviceruntime.googleapis.com/api/request_count\" AND metric.label.response_code=one_of(\"401\", \"403\")"
      duration   = local.ac.auth_failure.duration
      comparison = "COMPARISON_GT"
      aggregations {
        alignment_period     = local.ac.auth_failure.alignment_period
        per_series_aligner   = "ALIGN_RATE"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields = local.ac.auth_failure.group_by_method ? [
          "resource.label.method",
          "metric.label.response_code",
        ] : ["metric.label.response_code"]
      }
      threshold_value = local.ac.auth_failure.threshold
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "HTTP `$${metric.label.response_code}` authentication/authorization failures on `chronicle.googleapis.com` (method: `$${resource.label.method}`) exceeded ${local.ac.auth_failure.threshold} req/s for ${local.ac.auth_failure.duration}. Investigate misconfigured collectors, expired credentials, VPC Service Controls denials, or unauthorized API access."
    mime_type = "text/markdown"
  }
}
