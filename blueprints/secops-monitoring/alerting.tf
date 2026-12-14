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

# tfdoc:file:description Cloud Monitoring alert policies.

# ------------------------------------------------------------------------------
# Alerting Policies - Ingestion
# ------------------------------------------------------------------------------

locals {
  daily_threshold_bytes = floor((var.alerting_config.secops_ingestion_quota.yearly_quota_tb * 1024 * 1024 * 1024 * 1024) / 365)
  daily_threshold_gb    = format("%.2f", local.daily_threshold_bytes / 1073741824)

  forwarder_buffer_filter_parts = compact([
    "resource.type = \"chronicle.googleapis.com/Collector\"",
    "metric.type = \"chronicle.googleapis.com/forwarder/buffer_used\"",
    length(var.alerting_config.forwarder_buffer_usage.input_types) > 0 ? "metric.labels.input_type = one_of(${join(", ", [for t in var.alerting_config.forwarder_buffer_usage.input_types : "\"${t}\""])})" : "",
    length(var.alerting_config.forwarder_buffer_usage.buffer_types) > 0 ? "metric.labels.buffer_type = one_of(${join(", ", [for t in var.alerting_config.forwarder_buffer_usage.buffer_types : "\"${t}\""])})" : "",
  ])
  forwarder_buffer_filter = join(" AND ", local.forwarder_buffer_filter_parts)
}

resource "google_monitoring_alert_policy" "secops_ingestion_alert" {
  count                 = var.alerting_config.secops_ingestion.enabled ? 1 : 0
  enabled               = var.alerting_config.secops_ingestion.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Ingestion Rate close to ingestion limit."
  combiner              = "OR"
  notification_channels = [for _, channel in google_monitoring_notification_channel.channels : channel.name]
  user_labels = {
    severity = "warning"
  }

  conditions {
    display_name = "SecOps ingestion is over ${var.alerting_config.secops_ingestion.threshold}% of the quota"
    condition_prometheus_query_language {
      query               = "100 * sum(rate(chronicle_googleapis_com:ingestion_log_bytes_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[10m])) / min(min_over_time(chronicle_googleapis_com:ingestion_quota_limit{monitored_resource=\"chronicle.googleapis.com/Collector\"}[10m])) > ${var.alerting_config.secops_ingestion.threshold}"
      duration            = "600s"
      evaluation_interval = "60s"
    }
  }

  alert_strategy {
    auto_close = "604800s" # 7 days
  }

  documentation {
    content   = "The SecOps data ingestion rate has exceeded ${var.alerting_config.secops_ingestion.threshold}% of the provisioned burst quota for 10 minutes. Investigate noisy log sources or request a quota increase to prevent ingestion throttling."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "ingestion_quota_rejection" {
  count                 = var.alerting_config.ingestion_quota_rejection.enabled ? 1 : 0
  enabled               = var.alerting_config.ingestion_quota_rejection.notifications_enabled
  project               = var.project_id
  display_name          = "Ingestion Quota Rejection Alert Policy"
  combiner              = "OR"
  notification_channels = [for _, channel in google_monitoring_notification_channel.channels : channel.name]
  user_labels = {
    severity = "critical"
  }

  conditions {
    display_name = "Ingestion Quota Rejection"
    condition_prometheus_query_language {
      query               = "sum(rate(chronicle_googleapis_com:ingestion_log_quota_rejected_bytes_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[5m])) > 0"
      duration            = "300s"
      evaluation_interval = "60s"
    }
  }

  alert_strategy {
    auto_close = "604800s" # 7 days
  }

  documentation {
    content   = "Google SecOps is actively rejecting incoming log bytes because the ingestion quota limit has been exceeded. Inspect top-volume log types and collectors immediately to prevent data loss."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "secops_ingestion_quota_alert" {
  count                 = var.alerting_config.secops_ingestion_quota.enabled ? 1 : 0
  enabled               = var.alerting_config.secops_ingestion_quota.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Daily Ingestion Quota Exceeded"
  combiner              = "OR"
  notification_channels = [for _, channel in google_monitoring_notification_channel.channels : channel.name]
  user_labels = {
    severity = "warning"
  }

  conditions {
    display_name = "Daily Ingestion > Calculated Daily Quota"

    condition_prometheus_query_language {
      # Sums the increase of ingested bytes over the last 24 hours.
      query               = "sum(increase(chronicle_googleapis_com:ingestion_log_bytes_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[24h])) > ${local.daily_threshold_bytes}"
      duration            = "0s"
      evaluation_interval = "3600s"
    }
  }

  alert_strategy {
    auto_close = "604800s" # 7 days
  }

  documentation {
    content   = "The rolling 24-hour ingestion volume has exceeded the calculated daily budget of ${local.daily_threshold_gb} GiB (${var.alerting_config.secops_ingestion_quota.yearly_quota_tb} TiB / 365 days). Review top log types in the SecOps API & Ingestion Health dashboard."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Alerting Policies - Forwarders
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "forwarder_buffer_usage" {
  count                 = var.alerting_config.forwarder_buffer_usage.enabled ? 1 : 0
  enabled               = var.alerting_config.forwarder_buffer_usage.notifications_enabled
  project               = var.project_id
  display_name          = "Forwarder Buffer Usage High"
  combiner              = "OR"
  notification_channels = [for _, channel in google_monitoring_notification_channel.channels : channel.name]
  user_labels = {
    severity = "warning"
  }

  conditions {
    display_name = "Forwarder mean buffer used is more than ${var.alerting_config.forwarder_buffer_usage.threshold}% over 1 hour window"
    condition_threshold {
      filter          = local.forwarder_buffer_filter
      duration        = "0s"
      comparison      = "COMPARISON_GT"
      threshold_value = var.alerting_config.forwarder_buffer_usage.threshold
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
    auto_close = "604800s" # 7 days
  }

  documentation {
    content   = "Google SecOps forwarder (collector_id: $${resource.label.collector_id}, input_type: $${metric.label.input_type}, buffer_type: $${metric.label.buffer_type}) exceeded ${var.alerting_config.forwarder_buffer_usage.threshold}% mean buffer usage over 1 hour. Check forwarder connectivity, throughput, and host resources."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "secops_forwarder_silence" {
  count                 = var.alerting_config.secops_forwarder_silence.enabled ? 1 : 0
  enabled               = var.alerting_config.secops_forwarder_silence.notifications_enabled
  project               = var.project_id
  display_name          = "Detect Silent Google SecOps Forwarders"
  combiner              = "OR"
  notification_channels = [for _, channel in google_monitoring_notification_channel.channels : channel.name]
  user_labels = {
    severity = "warning"
  }

  conditions {
    display_name = "No logs received from a SecOps forwarder for ${var.alerting_config.secops_forwarder_silence.duration}"
    condition_absent {
      duration = var.alerting_config.secops_forwarder_silence.duration
      filter   = "metric.type=\"chronicle.googleapis.com/ingestion/log/record_count\" resource.type=\"chronicle.googleapis.com/Collector\""
      aggregations {
        alignment_period     = "300s"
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
    auto_close = "604800s" # 7 days
  }

  documentation {
    content   = "Google SecOps collector (collector_id: $${resource.label.collector_id}) has not sent any logs for ${var.alerting_config.secops_forwarder_silence.duration}. Verify collector health, credentials, and network reachability."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "forwarder_log_type_silence" {
  count                 = var.alerting_config.forwarder_log_type_silence.enabled ? 1 : 0
  enabled               = var.alerting_config.forwarder_log_type_silence.notifications_enabled
  project               = var.project_id
  display_name          = "Silent Chronicle Forwarder and LogType"
  combiner              = "OR"
  notification_channels = [for _, channel in google_monitoring_notification_channel.channels : channel.name]
  user_labels = {
    severity = "warning"
  }

  conditions {
    display_name = "Chronicle forwarder and log types silent for ${var.alerting_config.forwarder_log_type_silence.duration}"
    condition_absent {
      filter   = "resource.type = \"chronicle.googleapis.com/Collector\" AND metric.type = \"chronicle.googleapis.com/ingestion/log/record_count\""
      duration = var.alerting_config.forwarder_log_type_silence.duration
      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields      = ["resource.label.collector_id", "resource.label.log_type"]
      }
      trigger {
        count = 1
      }
    }
  }

  alert_strategy {
    auto_close = "604800s" # 7 days
  }

  documentation {
    content   = "No logs have been received for collector_id $${resource.label.collector_id} and log_type $${resource.label.log_type} for ${var.alerting_config.forwarder_log_type_silence.duration}. Check the upstream log source and collector pipeline."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Alerting Policies - Normalized Events
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "secops_normalized_events_drop" {
  count                 = var.alerting_config.secops_normalized_events_drop.enabled ? 1 : 0
  enabled               = var.alerting_config.secops_normalized_events_drop.notifications_enabled
  project               = var.project_id
  display_name          = "Detect drop in normalized events per raw logs ingested in Google SecOps"
  combiner              = "OR"
  notification_channels = [for _, channel in google_monitoring_notification_channel.channels : channel.name]
  user_labels = {
    severity = "warning"
  }

  conditions {
    display_name = "Decrease in ratio between ingested raw logs and normalized events per log type for ${var.alerting_config.secops_normalized_events_drop.duration}"
    condition_prometheus_query_language {
      query               = "(100 * (sum by (log_type) (increase(chronicle_googleapis_com:ingestion_log_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[1h])) - sum by (log_type) (increase(chronicle_googleapis_com:normalizer_event_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[1h]))) / sum by (log_type) (increase(chronicle_googleapis_com:ingestion_log_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[1h])) > ${var.alerting_config.secops_normalized_events_drop.threshold}) and (sum by (log_type) (increase(chronicle_googleapis_com:ingestion_log_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[1h])) > ${var.alerting_config.secops_normalized_events_drop.min_raw_logs})"
      duration            = var.alerting_config.secops_normalized_events_drop.duration
      evaluation_interval = "3600s" # 1 hour
    }
  }

  alert_strategy {
    auto_close = "604800s" # 7 days
  }

  documentation {
    content   = "Normalized UDM events dropped by more than ${var.alerting_config.secops_normalized_events_drop.threshold}% relative to ingested raw logs for log_type $${metric.label.log_type} over ${var.alerting_config.secops_normalized_events_drop.duration}. Inspect parser errors and recent parser/source schema changes."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Alerting Policies - Chronicle APIs
# ------------------------------------------------------------------------------

# Alert: High API Latency (p95 > threshold seconds for 5 minutes)
resource "google_monitoring_alert_policy" "high_latency_alert" {
  count                 = var.alerting_config.high_latency.enabled ? 1 : 0
  enabled               = var.alerting_config.high_latency.notifications_enabled
  project               = var.project_id
  display_name          = "Chronicle API - High p95 Latency (>${var.alerting_config.high_latency.threshold}s)"
  combiner              = "OR"
  notification_channels = [for _, channel in google_monitoring_notification_channel.channels : channel.name]
  user_labels = {
    severity = "warning"
  }

  conditions {
    display_name = "Chronicle API p95 latency exceeds ${var.alerting_config.high_latency.threshold}s"
    condition_threshold {
      filter     = "metric.type=\"serviceruntime.googleapis.com/api/request_latencies\" resource.type=\"consumed_api\" resource.label.service=\"chronicle.googleapis.com\""
      duration   = "300s" # 5 minutes
      comparison = "COMPARISON_GT"
      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_PERCENTILE_95"
        cross_series_reducer = "REDUCE_MEAN"
      }
      threshold_value = var.alerting_config.high_latency.threshold
    }
  }

  alert_strategy {
    auto_close = "604800s" # 7 days
  }

  documentation {
    content   = "The 95th-percentile request latency for `chronicle.googleapis.com` exceeded ${var.alerting_config.high_latency.threshold}s for 5 minutes. Check SecOps API health, query complexity, and Google Cloud Service Health."
    mime_type = "text/markdown"
  }
}

# Alert: High 5xx Error Rate (sustained 5xx requests/sec for 5 minutes)
resource "google_monitoring_alert_policy" "high_error_rate_alert" {
  count                 = var.alerting_config.high_error_rate.enabled ? 1 : 0
  enabled               = var.alerting_config.high_error_rate.notifications_enabled
  project               = var.project_id
  display_name          = "Chronicle API - High 5xx Error Rate"
  combiner              = "OR"
  notification_channels = [for _, channel in google_monitoring_notification_channel.channels : channel.name]
  user_labels = {
    severity = "warning"
  }

  conditions {
    display_name = "Chronicle API 5xx rate exceeds ${var.alerting_config.high_error_rate.threshold} req/s"
    condition_threshold {
      filter     = "metric.type=\"serviceruntime.googleapis.com/api/request_count\" resource.type=\"consumed_api\" resource.label.service=\"chronicle.googleapis.com\" metric.label.response_code_class=\"5xx\""
      duration   = "300s"
      comparison = "COMPARISON_GT"
      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_RATE"
        cross_series_reducer = "REDUCE_SUM"
      }
      threshold_value = var.alerting_config.high_error_rate.threshold
    }
  }

  alert_strategy {
    auto_close = "604800s" # 7 days
  }

  documentation {
    content   = "Server-side 5xx errors on `chronicle.googleapis.com` exceeded ${var.alerting_config.high_error_rate.threshold} req/s for 5 minutes. Check Cloud Logging for failing API methods and Google Cloud Service Health."
    mime_type = "text/markdown"
  }
}

# Alert: Authentication Failures Spike (sustained 401/403 requests/sec)
resource "google_monitoring_alert_policy" "auth_failure_alert" {
  count                 = var.alerting_config.auth_failure.enabled ? 1 : 0
  enabled               = var.alerting_config.auth_failure.notifications_enabled
  project               = var.project_id
  display_name          = "Chronicle API - High Auth Failures"
  combiner              = "OR"
  notification_channels = [for _, channel in google_monitoring_notification_channel.channels : channel.name]
  user_labels = {
    severity = "warning"
  }

  conditions {
    display_name = "Chronicle API 401/403 rate exceeds ${var.alerting_config.auth_failure.threshold} req/s"
    condition_threshold {
      filter     = "metric.type=\"serviceruntime.googleapis.com/api/request_count\" resource.type=\"consumed_api\" resource.label.service=\"chronicle.googleapis.com\" (metric.label.response_code=\"401\" OR metric.label.response_code=\"403\")"
      duration   = "60s"
      comparison = "COMPARISON_GT"
      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_RATE"
        cross_series_reducer = "REDUCE_SUM"
      }
      threshold_value = var.alerting_config.auth_failure.threshold
    }
  }

  alert_strategy {
    auto_close = "604800s" # 7 days
  }

  documentation {
    content   = "Authentication/authorization failures (HTTP 401/403) on `chronicle.googleapis.com` exceeded ${var.alerting_config.auth_failure.threshold} req/s. Investigate misconfigured collectors, expired credentials, VPC-SC denials, or unauthorized API access attempts."
    mime_type = "text/markdown"
  }
}
