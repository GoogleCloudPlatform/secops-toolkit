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

# tfdoc:file:description Tier 1 native Cloud Monitoring alert policies (CMEK, Health Hub, parsers, agents, pipelines, API quotas, and silent hosts).

# ------------------------------------------------------------------------------
# Compliance - CMEK (BETA metric; always true for non-CMEK tenants)
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "cmek_instance_unhealthy" {
  count                 = local.ac.cmek_instance_unhealthy.enabled ? 1 : 0
  enabled               = local.ac.cmek_instance_unhealthy.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps CMEK Instance Unhealthy"
  combiner              = "OR"
  severity              = local.ac.cmek_instance_unhealthy.severity
  notification_channels = local.resolved_channels.cmek_instance_unhealthy
  user_labels = {
    service  = "secops"
    domain   = "compliance"
    severity = lower(local.ac.cmek_instance_unhealthy.severity)
    priority = lower(local.ac.cmek_instance_unhealthy.priority)
  }

  conditions {
    display_name = "Chronicle CMEK health status is false"
    condition_threshold {
      filter          = "resource.type = \"chronicle.googleapis.com/Compliance\" AND metric.type = \"chronicle.googleapis.com/compliance/cmek/instance_healthy\""
      duration        = local.ac.cmek_instance_unhealthy.duration
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_COUNT_FALSE"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields = [
          "resource.label.instance_id",
          "metric.label.key_id",
          "metric.label.key_disabled_reason",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "The Customer-Managed Encryption Key (CMEK) for Google SecOps instance `$${resource.label.instance_id}` (`key_id`: `$${metric.label.key_id}`) is unhealthy or inaccessible (`reason`: `$${metric.label.key_disabled_reason}`). Restore Cloud KMS/EKM key access immediately; Google SecOps deletes inaccessible data after 30 days."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Feeds & Ingestion Sources - Health Hub is_unhealthy metrics & backlog
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "outofband_feed_unhealthy" {
  count                 = local.ac.outofband_feed_unhealthy.enabled ? 1 : 0
  enabled               = local.ac.outofband_feed_unhealthy.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Out-of-Band Feed Unhealthy"
  combiner              = "OR"
  severity              = local.ac.outofband_feed_unhealthy.severity
  notification_channels = local.resolved_channels.outofband_feed_unhealthy
  user_labels = {
    service  = "secops"
    domain   = "feeds"
    severity = lower(local.ac.outofband_feed_unhealthy.severity)
    priority = lower(local.ac.outofband_feed_unhealthy.priority)
  }

  conditions {
    display_name = "Out-of-band feed reported unhealthy for ${local.ac.outofband_feed_unhealthy.duration}"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/LogType\"",
        length(local.ac.outofband_feed_unhealthy.excluded_log_types) > 0 ? "resource.label.log_type != one_of(${join(", ", [for lt in local.ac.outofband_feed_unhealthy.excluded_log_types : "\"${lt}\""])})" : "",
        "metric.type = \"chronicle.googleapis.com/outofband/log/is_unhealthy\"",
        length(local.ac.outofband_feed_unhealthy.states) > 0 ? "metric.label.state = one_of(${join(", ", [for s in local.ac.outofband_feed_unhealthy.states : "\"${s}\""])})" : "",
        length(local.ac.outofband_feed_unhealthy.excluded_feed_names) > 0 ? "metric.label.feed_name != one_of(${join(", ", [for f in local.ac.outofband_feed_unhealthy.excluded_feed_names : "\"${f}\""])})" : "",
      ]))
      duration        = local.ac.outofband_feed_unhealthy.duration
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_MAX"
        cross_series_reducer = "REDUCE_MAX"
        group_by_fields = [
          "resource.label.log_type",
          "metric.label.feed_name",
          "metric.label.state",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Out-of-band feed `$${metric.label.feed_name}` (`log_type`: `$${resource.label.log_type}`) reported unhealthy (`state`: `$${metric.label.state}`) for ${local.ac.outofband_feed_unhealthy.duration}. Inspect the feed in Google SecOps Health Hub (Data Health Deep Dive) and check feed credentials or `chronicle.googleapis.com/ingestion_activity` logs."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "https_push_feed_unhealthy" {
  count                 = local.ac.https_push_feed_unhealthy.enabled ? 1 : 0
  enabled               = local.ac.https_push_feed_unhealthy.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps HTTPS Push Feed Unhealthy"
  combiner              = "OR"
  severity              = local.ac.https_push_feed_unhealthy.severity
  notification_channels = local.resolved_channels.https_push_feed_unhealthy
  user_labels = {
    service  = "secops"
    domain   = "feeds"
    severity = lower(local.ac.https_push_feed_unhealthy.severity)
    priority = lower(local.ac.https_push_feed_unhealthy.priority)
  }

  conditions {
    display_name = "HTTPS push feed reported unhealthy for ${local.ac.https_push_feed_unhealthy.duration}"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/Collector\"",
        length(local.ac.https_push_feed_unhealthy.excluded_log_types) > 0 ? "resource.label.log_type != one_of(${join(", ", [for lt in local.ac.https_push_feed_unhealthy.excluded_log_types : "\"${lt}\""])})" : "",
        "metric.type = \"chronicle.googleapis.com/https_push/is_unhealthy\"",
        length(local.ac.https_push_feed_unhealthy.states) > 0 ? "metric.label.state = one_of(${join(", ", [for s in local.ac.https_push_feed_unhealthy.states : "\"${s}\""])})" : "",
        length(local.ac.https_push_feed_unhealthy.excluded_feed_names) > 0 ? "metric.label.feed_name != one_of(${join(", ", [for f in local.ac.https_push_feed_unhealthy.excluded_feed_names : "\"${f}\""])})" : "",
      ]))
      duration        = local.ac.https_push_feed_unhealthy.duration
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_MAX"
        cross_series_reducer = "REDUCE_MAX"
        group_by_fields = [
          "resource.label.collector_id",
          "resource.label.log_type",
          "metric.label.feed_name",
          "metric.label.state",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "HTTPS push feed `$${metric.label.feed_name}` (`log_type`: `$${resource.label.log_type}`, webhook/Firehose/Pub/Sub) reported unhealthy (`state`: `$${metric.label.state}`) for ${local.ac.https_push_feed_unhealthy.duration}. Inspect the feed in Google SecOps Health Hub and verify webhook secret/API key health."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "azure_event_hub_unhealthy" {
  count                 = local.ac.azure_event_hub_unhealthy.enabled ? 1 : 0
  enabled               = local.ac.azure_event_hub_unhealthy.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Azure Event Hub Feed Unhealthy"
  combiner              = "OR"
  severity              = local.ac.azure_event_hub_unhealthy.severity
  notification_channels = local.resolved_channels.azure_event_hub_unhealthy
  user_labels = {
    service  = "secops"
    domain   = "feeds"
    severity = lower(local.ac.azure_event_hub_unhealthy.severity)
    priority = lower(local.ac.azure_event_hub_unhealthy.priority)
  }

  conditions {
    display_name = "Azure Event Hub feed reported unhealthy for ${local.ac.azure_event_hub_unhealthy.duration}"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/Collector\"",
        "metric.type = \"chronicle.googleapis.com/azure_event_hub/is_unhealthy\"",
        length(local.ac.azure_event_hub_unhealthy.states) > 0 ? "metric.label.state = one_of(${join(", ", [for s in local.ac.azure_event_hub_unhealthy.states : "\"${s}\""])})" : "",
        length(local.ac.azure_event_hub_unhealthy.excluded_feed_names) > 0 ? "metric.label.feed_name != one_of(${join(", ", [for f in local.ac.azure_event_hub_unhealthy.excluded_feed_names : "\"${f}\""])})" : "",
      ]))
      duration        = local.ac.azure_event_hub_unhealthy.duration
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_MAX"
        cross_series_reducer = "REDUCE_MAX"
        group_by_fields = [
          "resource.label.collector_id",
          "resource.label.log_type",
          "metric.label.feed_name",
          "metric.label.state",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Azure Event Hub feed `$${metric.label.feed_name}` (`log_type`: `$${resource.label.log_type}`) reported unhealthy (`state`: `$${metric.label.state}`) for ${local.ac.azure_event_hub_unhealthy.duration}. Verify Azure Event Hub credentials, consumer group, and network access in Google SecOps Health Hub."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "native_gcp_ingestion_unhealthy" {
  count                 = local.ac.native_gcp_ingestion_unhealthy.enabled ? 1 : 0
  enabled               = local.ac.native_gcp_ingestion_unhealthy.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Native GCP Ingestion Unhealthy"
  combiner              = "OR"
  severity              = local.ac.native_gcp_ingestion_unhealthy.severity
  notification_channels = local.resolved_channels.native_gcp_ingestion_unhealthy
  user_labels = {
    service  = "secops"
    domain   = "feeds"
    severity = lower(local.ac.native_gcp_ingestion_unhealthy.severity)
    priority = lower(local.ac.native_gcp_ingestion_unhealthy.priority)
  }

  conditions {
    display_name = "Native GCP ingestion reported unhealthy for ${local.ac.native_gcp_ingestion_unhealthy.duration}"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/Collector\"",
        length(local.ac.native_gcp_ingestion_unhealthy.excluded_log_types) > 0 ? "resource.label.log_type != one_of(${join(", ", [for lt in local.ac.native_gcp_ingestion_unhealthy.excluded_log_types : "\"${lt}\""])})" : "",
        "metric.type = \"chronicle.googleapis.com/gcp/is_unhealthy\"",
        length(local.ac.native_gcp_ingestion_unhealthy.states) > 0 ? "metric.label.state = one_of(${join(", ", [for s in local.ac.native_gcp_ingestion_unhealthy.states : "\"${s}\""])})" : "",
      ]))
      duration        = local.ac.native_gcp_ingestion_unhealthy.duration
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_MAX"
        cross_series_reducer = "REDUCE_MAX"
        group_by_fields = [
          "resource.label.log_type",
          "metric.label.state",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Native Google Cloud direct ingestion for `log_type` `$${resource.label.log_type}` reported unhealthy (`state`: `$${metric.label.state}`) for ${local.ac.native_gcp_ingestion_unhealthy.duration}. Check Google Cloud log ingestion settings, org/folder associations, and Health Hub."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "native_workspace_unhealthy" {
  count                 = local.ac.native_workspace_unhealthy.enabled ? 1 : 0
  enabled               = local.ac.native_workspace_unhealthy.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Native Workspace Ingestion Unhealthy"
  combiner              = "OR"
  severity              = local.ac.native_workspace_unhealthy.severity
  notification_channels = local.resolved_channels.native_workspace_unhealthy
  user_labels = {
    service  = "secops"
    domain   = "feeds"
    severity = lower(local.ac.native_workspace_unhealthy.severity)
    priority = lower(local.ac.native_workspace_unhealthy.priority)
  }

  conditions {
    display_name = "Native Google Workspace ingestion reported unhealthy for ${local.ac.native_workspace_unhealthy.duration}"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/Collector\"",
        length(local.ac.native_workspace_unhealthy.excluded_log_types) > 0 ? "resource.label.log_type != one_of(${join(", ", [for lt in local.ac.native_workspace_unhealthy.excluded_log_types : "\"${lt}\""])})" : "",
        "metric.type = \"chronicle.googleapis.com/workspace/is_unhealthy\"",
        length(local.ac.native_workspace_unhealthy.states) > 0 ? "metric.label.state = one_of(${join(", ", [for s in local.ac.native_workspace_unhealthy.states : "\"${s}\""])})" : "",
      ]))
      duration        = local.ac.native_workspace_unhealthy.duration
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_MAX"
        cross_series_reducer = "REDUCE_MAX"
        group_by_fields = [
          "resource.label.log_type",
          "metric.label.state",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Native Google Workspace ingestion for `log_type` `$${resource.label.log_type}` reported unhealthy (`state`: `$${metric.label.state}`) for ${local.ac.native_workspace_unhealthy.duration}. Inspect Google Workspace feed/integration configuration in Health Hub."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "ingestion_source_unhealthy" {
  count                 = local.ac.ingestion_source_unhealthy.enabled ? 1 : 0
  enabled               = local.ac.ingestion_source_unhealthy.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Ingestion Source Unhealthy"
  combiner              = "OR"
  severity              = local.ac.ingestion_source_unhealthy.severity
  notification_channels = local.resolved_channels.ingestion_source_unhealthy
  user_labels = {
    service  = "secops"
    domain   = "ingestion"
    severity = lower(local.ac.ingestion_source_unhealthy.severity)
    priority = lower(local.ac.ingestion_source_unhealthy.priority)
  }

  conditions {
    display_name = "Ingestion source reported unhealthy for ${local.ac.ingestion_source_unhealthy.duration}"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/Collector\"",
        length(local.ac.ingestion_source_unhealthy.excluded_log_types) > 0 ? "resource.label.log_type != one_of(${join(", ", [for lt in local.ac.ingestion_source_unhealthy.excluded_log_types : "\"${lt}\""])})" : "",
        "metric.type = \"chronicle.googleapis.com/ingestion/is_unhealthy\"",
        length(local.ac.ingestion_source_unhealthy.states) > 0 ? "metric.label.state = one_of(${join(", ", [for s in local.ac.ingestion_source_unhealthy.states : "\"${s}\""])})" : "",
      ]))
      duration        = local.ac.ingestion_source_unhealthy.duration
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_MAX"
        cross_series_reducer = "REDUCE_MAX"
        group_by_fields = [
          "resource.label.collector_id",
          "resource.label.log_type",
          "metric.label.state",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Ingestion source (`collector_id`: `$${resource.label.collector_id}`, `log_type`: `$${resource.label.log_type}`) reported unhealthy (`state`: `$${metric.label.state}`) for ${local.ac.ingestion_source_unhealthy.duration}. Note: this catch-all policy overlaps with the per-mechanism `*_unhealthy` policies."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "outofband_backlog_growing" {
  count                 = local.ac.outofband_backlog_growing.enabled ? 1 : 0
  enabled               = local.ac.outofband_backlog_growing.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Out-of-Band Feed Backlog Growing"
  combiner              = "OR"
  severity              = local.ac.outofband_backlog_growing.severity
  notification_channels = local.resolved_channels.outofband_backlog_growing
  user_labels = {
    service  = "secops"
    domain   = "feeds"
    severity = lower(local.ac.outofband_backlog_growing.severity)
    priority = lower(local.ac.outofband_backlog_growing.priority)
  }

  conditions {
    display_name = "Out-of-band feed backlog file count > ${local.ac.outofband_backlog_growing.file_count_threshold} for ${local.ac.outofband_backlog_growing.duration}"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/LogType\"",
        "metric.type = \"chronicle.googleapis.com/outofband/log/backlog_file_count\"",
        length(local.ac.outofband_backlog_growing.excluded_feed_names) > 0 ? "metric.label.feed_name != one_of(${join(", ", [for f in local.ac.outofband_backlog_growing.excluded_feed_names : "\"${f}\""])})" : "",
      ]))
      duration        = local.ac.outofband_backlog_growing.duration
      comparison      = "COMPARISON_GT"
      threshold_value = local.ac.outofband_backlog_growing.file_count_threshold
      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_MIN"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields = [
          "resource.label.log_type",
          "metric.label.feed_name",
          "metric.label.state",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Out-of-band feed `$${metric.label.feed_name}` (`log_type`: `$${resource.label.log_type}`, `state`: `$${metric.label.state}`) has more than ${local.ac.outofband_backlog_growing.file_count_threshold} files parked in backlog for ${local.ac.outofband_backlog_growing.duration} due to burst or per-log-type quota exhaustion. Pull-based buffer storage retains parked data for up to 90 days before dropping it. (BETA metric.)"
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Parsing & Normalization
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "normalizer_unhealthy" {
  count                 = local.ac.normalizer_unhealthy.enabled ? 1 : 0
  enabled               = local.ac.normalizer_unhealthy.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Parser Normalization Unhealthy"
  combiner              = "OR"
  severity              = local.ac.normalizer_unhealthy.severity
  notification_channels = local.resolved_channels.normalizer_unhealthy
  user_labels = {
    service  = "secops"
    domain   = "normalization"
    severity = lower(local.ac.normalizer_unhealthy.severity)
    priority = lower(local.ac.normalizer_unhealthy.priority)
  }

  conditions {
    display_name = "Normalizer reported unhealthy for ${local.ac.normalizer_unhealthy.duration}"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/Collector\"",
        length(local.ac.normalizer_unhealthy.excluded_log_types) > 0 ? "resource.label.log_type != one_of(${join(", ", [for lt in local.ac.normalizer_unhealthy.excluded_log_types : "\"${lt}\""])})" : "",
        "metric.type = \"chronicle.googleapis.com/normalizer/is_unhealthy\"",
        length(local.ac.normalizer_unhealthy.states) > 0 ? "metric.label.state = one_of(${join(", ", [for s in local.ac.normalizer_unhealthy.states : "\"${s}\""])})" : "",
      ]))
      duration        = local.ac.normalizer_unhealthy.duration
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_MAX"
        cross_series_reducer = "REDUCE_MAX"
        group_by_fields = [
          "resource.label.log_type",
          "metric.label.state",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Parser health for `log_type` `$${resource.label.log_type}` reported unhealthy (`state`: `$${metric.label.state}`) for ${local.ac.normalizer_unhealthy.duration} based on Health Hub's 15-day seasonal normalization-ratio baseline. Inspect parser errors in Health Hub (Data Health Deep Dive)."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "parser_failure_rate" {
  count                 = local.ac.parser_failure_rate.enabled ? 1 : 0
  enabled               = local.ac.parser_failure_rate.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Parser Failure Rate High"
  combiner              = "OR"
  severity              = local.ac.parser_failure_rate.severity
  notification_channels = local.resolved_channels.parser_failure_rate
  user_labels = {
    service  = "secops"
    domain   = "normalization"
    severity = lower(local.ac.parser_failure_rate.severity)
    priority = lower(local.ac.parser_failure_rate.priority)
  }

  conditions {
    display_name = "Parser failure rate > ${local.ac.parser_failure_rate.threshold}% for ${local.ac.parser_failure_rate.duration}"
    condition_prometheus_query_language {
      query               = "(100 * sum by (log_type) (increase(chronicle_googleapis_com:normalizer_log_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\",state=~\"failed_parsing|failed_indexing\"${local.parser_fail_exclude_lt_selector}}[1h])) / sum by (log_type) (increase(chronicle_googleapis_com:normalizer_log_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.parser_fail_exclude_lt_selector}}[1h])) > ${local.ac.parser_failure_rate.threshold}) and (sum by (log_type) (increase(chronicle_googleapis_com:normalizer_log_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.parser_fail_exclude_lt_selector}}[1h])) > ${local.ac.parser_failure_rate.min_logs})"
      duration            = local.ac.parser_failure_rate.duration
      evaluation_interval = local.ac.parser_failure_rate.evaluation_interval
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "More than ${local.ac.parser_failure_rate.threshold}% of logs for `log_type` `$${metric.label.log_type}` failed parsing or indexing over 1 hour (intentional parser drops are recorded separately under `state = \"dropped\"`). Check `normalizer/log/record_count` in the ingestion dashboard or Health Hub."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "event_validation_failure_rate" {
  count                 = local.ac.event_validation_failure_rate.enabled ? 1 : 0
  enabled               = local.ac.event_validation_failure_rate.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Event Validation Failure Rate High"
  combiner              = "OR"
  severity              = local.ac.event_validation_failure_rate.severity
  notification_channels = local.resolved_channels.event_validation_failure_rate
  user_labels = {
    service  = "secops"
    domain   = "normalization"
    severity = lower(local.ac.event_validation_failure_rate.severity)
    priority = lower(local.ac.event_validation_failure_rate.priority)
  }

  conditions {
    display_name = "Event validation/enrichment failure rate > ${local.ac.event_validation_failure_rate.threshold}% for ${local.ac.event_validation_failure_rate.duration}"
    condition_prometheus_query_language {
      query               = "(100 * sum by (log_type) (increase(chronicle_googleapis_com:normalizer_event_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\",state=~\"failed_validation|failed_enrichment\"${local.event_val_exclude_lt_selector}}[1h])) / sum by (log_type) (increase(chronicle_googleapis_com:normalizer_event_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.event_val_exclude_lt_selector}}[1h])) > ${local.ac.event_validation_failure_rate.threshold}) and (sum by (log_type) (increase(chronicle_googleapis_com:normalizer_event_record_count{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.event_val_exclude_lt_selector}}[1h])) > ${local.ac.event_validation_failure_rate.min_events})"
      duration            = local.ac.event_validation_failure_rate.duration
      evaluation_interval = local.ac.event_validation_failure_rate.evaluation_interval
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "More than ${local.ac.event_validation_failure_rate.threshold}% of generated UDM events for `log_type` `$${metric.label.log_type}` failed validation or enrichment over 1 hour (`normalizer/event/record_count`). Inspect parser output and recent parser or extension changes in Health Hub."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Collection Agents (Bindplane / OpenTelemetry)
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "agent_exporter_refused" {
  count                 = local.ac.agent_exporter_refused.enabled ? 1 : 0
  enabled               = local.ac.agent_exporter_refused.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Collection Agent Exporter Refused Spans"
  combiner              = "OR"
  severity              = local.ac.agent_exporter_refused.severity
  notification_channels = local.resolved_channels.agent_exporter_refused
  user_labels = {
    service  = "secops"
    domain   = "agents"
    severity = lower(local.ac.agent_exporter_refused.severity)
    priority = lower(local.ac.agent_exporter_refused.priority)
  }

  conditions {
    display_name = "Collection agent exporter refused spans > 0 for ${local.ac.agent_exporter_refused.duration}"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/Collector\"",
        length(local.ac.agent_exporter_refused.excluded_collector_ids) > 0 ? "resource.label.collector_id != one_of(${join(", ", [for id in local.ac.agent_exporter_refused.excluded_collector_ids : "\"${id}\""])})" : "",
        "metric.type = \"chronicle.googleapis.com/agent/exporter_refused_spans_count\"",
      ]))
      duration        = local.ac.agent_exporter_refused.duration
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields = [
          "resource.label.collector_id",
          "metric.label.input_type",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Collection agent `$${resource.label.collector_id}` (exporter: `$${metric.label.input_type}`) refused spans for ${local.ac.agent_exporter_refused.duration}. Check queue saturation, SecOps burst-limit rejections, credentials, and network connectivity."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "agent_exporter_queue_high" {
  count                 = local.ac.agent_exporter_queue_high.enabled ? 1 : 0
  enabled               = local.ac.agent_exporter_queue_high.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Collection Agent Exporter Queue High"
  combiner              = "OR"
  severity              = local.ac.agent_exporter_queue_high.severity
  notification_channels = local.resolved_channels.agent_exporter_queue_high
  user_labels = {
    service  = "secops"
    domain   = "agents"
    severity = lower(local.ac.agent_exporter_queue_high.severity)
    priority = lower(local.ac.agent_exporter_queue_high.priority)
  }

  conditions {
    display_name = "Collection agent exporter queue utilization > ${local.ac.agent_exporter_queue_high.threshold}% for ${local.ac.agent_exporter_queue_high.duration}"
    condition_prometheus_query_language {
      query               = "100 * sum by (collector_id, input_type) (avg_over_time(chronicle_googleapis_com:agent_exporter_queue_size{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.agent_queue_exclude_selector}}[5m])) / (sum by (collector_id, input_type) (avg_over_time(chronicle_googleapis_com:agent_exporter_queue_capacity{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.agent_queue_exclude_selector}}[5m])) > 0) > ${local.ac.agent_exporter_queue_high.threshold}"
      duration            = local.ac.agent_exporter_queue_high.duration
      evaluation_interval = "60s"
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Collection agent `$${metric.label.collector_id}` (exporter: `$${metric.label.input_type}`) exporter queue exceeded ${local.ac.agent_exporter_queue_high.threshold}% capacity for ${local.ac.agent_exporter_queue_high.duration}. Inspect agent throughput, persistent buffer size, and upstream HTTP 429/5xx responses."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "agent_silence" {
  count                 = local.ac.agent_silence.enabled ? 1 : 0
  enabled               = local.ac.agent_silence.notifications_enabled
  project               = var.project_id
  display_name          = "Detect Silent SecOps Collection Agents"
  combiner              = "OR"
  severity              = local.ac.agent_silence.severity
  notification_channels = local.resolved_channels.agent_silence
  user_labels = {
    service  = "secops"
    domain   = "agents"
    severity = lower(local.ac.agent_silence.severity)
    priority = lower(local.ac.agent_silence.priority)
  }

  conditions {
    display_name = "No accepted spans from a collection agent for ${local.ac.agent_silence.duration}"
    condition_absent {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/Collector\"",
        length(local.ac.agent_silence.included_collector_ids) > 0 ? "resource.label.collector_id = one_of(${join(", ", [for id in local.ac.agent_silence.included_collector_ids : "\"${id}\""])})" : "",
        length(local.ac.agent_silence.excluded_collector_ids) > 0 ? "resource.label.collector_id != one_of(${join(", ", [for id in local.ac.agent_silence.excluded_collector_ids : "\"${id}\""])})" : "",
        "metric.type = \"chronicle.googleapis.com/agent/exporter_accepted_spans_count\"",
      ]))
      duration = local.ac.agent_silence.duration
      aggregations {
        alignment_period     = local.ac.agent_silence.alignment_period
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
    content   = "Collection agent `$${resource.label.collector_id}` has reported no exporter-accepted spans for ${local.ac.agent_silence.duration} (plus ${local.ac.agent_silence.alignment_period} alignment window). Verify the Bindplane/collection agent host, service status, and egress connectivity."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Data Processing Pipelines (opt-in)
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "pipeline_high_latency" {
  count                 = local.ac.pipeline_high_latency.enabled ? 1 : 0
  enabled               = local.ac.pipeline_high_latency.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Log Processing Pipeline High Latency"
  combiner              = "OR"
  severity              = local.ac.pipeline_high_latency.severity
  notification_channels = local.resolved_channels.pipeline_high_latency
  user_labels = {
    service  = "secops"
    domain   = "pipelines"
    severity = lower(local.ac.pipeline_high_latency.severity)
    priority = lower(local.ac.pipeline_high_latency.priority)
  }

  conditions {
    display_name = "Pipeline p95 processing latency > ${local.ac.pipeline_high_latency.threshold_ms} ms for ${local.ac.pipeline_high_latency.duration}"
    condition_threshold {
      filter          = "resource.type = \"chronicle.googleapis.com/Collector\" AND metric.type = \"chronicle.googleapis.com/log_processing_pipeline/processing_latencies\""
      duration        = local.ac.pipeline_high_latency.duration
      comparison      = "COMPARISON_GT"
      threshold_value = local.ac.pipeline_high_latency.threshold_ms
      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_DELTA"
        cross_series_reducer = "REDUCE_PERCENTILE_95"
        group_by_fields = [
          "metric.label.pipeline_id",
          "metric.label.processor_id",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Log processing pipeline `$${metric.label.pipeline_id}` (processor: `$${metric.label.processor_id}`) p95 latency exceeded ${local.ac.pipeline_high_latency.threshold_ms} ms for ${local.ac.pipeline_high_latency.duration}. Note: low-volume pipelines (< 4 MB) normally average 700 ms to 2 s."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "pipeline_drop_rate" {
  count                 = local.ac.pipeline_drop_rate.enabled ? 1 : 0
  enabled               = local.ac.pipeline_drop_rate.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Log Processing Pipeline High Drop Rate"
  combiner              = "OR"
  severity              = local.ac.pipeline_drop_rate.severity
  notification_channels = local.resolved_channels.pipeline_drop_rate
  user_labels = {
    service  = "secops"
    domain   = "pipelines"
    severity = lower(local.ac.pipeline_drop_rate.severity)
    priority = lower(local.ac.pipeline_drop_rate.priority)
  }

  conditions {
    display_name = "Pipeline dropped > ${local.ac.pipeline_drop_rate.threshold}% of ingested logs for ${local.ac.pipeline_drop_rate.duration}"
    condition_prometheus_query_language {
      query               = "(100 * (sum by (pipeline_id, processor_id) (increase(chronicle_googleapis_com:log_processing_pipeline_ingested_log_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[1h])) - (sum by (pipeline_id, processor_id) (increase(chronicle_googleapis_com:log_processing_pipeline_emitted_log_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[1h])) or (sum by (pipeline_id, processor_id) (increase(chronicle_googleapis_com:log_processing_pipeline_ingested_log_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[1h])) * 0))) / sum by (pipeline_id, processor_id) (increase(chronicle_googleapis_com:log_processing_pipeline_ingested_log_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[1h])) > ${local.ac.pipeline_drop_rate.threshold}) and (sum by (pipeline_id, processor_id) (increase(chronicle_googleapis_com:log_processing_pipeline_ingested_log_count{monitored_resource=\"chronicle.googleapis.com/Collector\"}[1h])) > ${local.ac.pipeline_drop_rate.min_logs})"
      duration            = local.ac.pipeline_drop_rate.duration
      evaluation_interval = "300s"
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Log processing pipeline `$${metric.label.pipeline_id}` (processor: `$${metric.label.processor_id}`) dropped more than ${local.ac.pipeline_drop_rate.threshold}% of ingested logs over 1 hour. Verify whether the drop ratio reflects intentional filtering rules or a misconfigured processor."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Legacy Forwarders - Additional opt-in metrics (EOL Jan 1, 2027)
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "forwarder_log_drops" {
  count                 = local.ac.forwarder_log_drops.enabled ? 1 : 0
  enabled               = local.ac.forwarder_log_drops.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Legacy Forwarder Log Drops"
  combiner              = "OR"
  severity              = local.ac.forwarder_log_drops.severity
  notification_channels = local.resolved_channels.forwarder_log_drops
  user_labels = {
    service  = "secops"
    domain   = "forwarders"
    severity = lower(local.ac.forwarder_log_drops.severity)
    priority = lower(local.ac.forwarder_log_drops.priority)
  }

  conditions {
    display_name = "Forwarder dropped logs > 0 for ${local.ac.forwarder_log_drops.duration}"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/Collector\"",
        length(local.ac.forwarder_log_drops.excluded_collector_ids) > 0 ? "resource.label.collector_id != one_of(${join(", ", [for id in local.ac.forwarder_log_drops.excluded_collector_ids : "\"${id}\""])})" : "",
        "metric.type = \"chronicle.googleapis.com/forwarder/log/drop_count\"",
        length(local.ac.forwarder_log_drops.excluded_reasons) > 0 ? "metric.label.reason != one_of(${join(", ", [for r in local.ac.forwarder_log_drops.excluded_reasons : "\"${r}\""])})" : "",
      ]))
      duration        = local.ac.forwarder_log_drops.duration
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields = [
          "resource.label.collector_id",
          "metric.label.input_type",
          "metric.label.reason",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Legacy forwarder `$${resource.label.collector_id}` (`input_type`: `$${metric.label.input_type}`) dropped logs with reason `$${metric.label.reason}` for ${local.ac.forwarder_log_drops.duration}. Note: legacy forwarder EOL is January 1, 2027."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "forwarder_heartbeat_stale" {
  count                 = local.ac.forwarder_heartbeat_stale.enabled ? 1 : 0
  enabled               = local.ac.forwarder_heartbeat_stale.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Legacy Forwarder Heartbeat Stale"
  combiner              = "OR"
  severity              = local.ac.forwarder_heartbeat_stale.severity
  notification_channels = local.resolved_channels.forwarder_heartbeat_stale
  user_labels = {
    service  = "secops"
    domain   = "forwarders"
    severity = lower(local.ac.forwarder_heartbeat_stale.severity)
    priority = lower(local.ac.forwarder_heartbeat_stale.priority)
  }

  conditions {
    display_name = "Forwarder last heartbeat older than ${local.ac.forwarder_heartbeat_stale.max_age_seconds}s"
    condition_prometheus_query_language {
      query               = "(time() - max by (collector_id) (chronicle_googleapis_com:forwarder_last_heartbeat{monitored_resource=\"chronicle.googleapis.com/Collector\"${local.fwd_hb_exclude_selector}})) > ${local.ac.forwarder_heartbeat_stale.max_age_seconds}"
      duration            = local.ac.forwarder_heartbeat_stale.duration
      evaluation_interval = "60s"
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Legacy forwarder `$${metric.label.collector_id}` has not updated its heartbeat for more than ${local.ac.forwarder_heartbeat_stale.max_age_seconds}s. Note: legacy forwarder EOL is January 1, 2027."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "forwarder_resource_high" {
  count                 = local.ac.forwarder_resource_high.enabled ? 1 : 0
  enabled               = local.ac.forwarder_resource_high.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Legacy Forwarder Container Resource Usage High"
  combiner              = "OR"
  severity              = local.ac.forwarder_resource_high.severity
  notification_channels = local.resolved_channels.forwarder_resource_high
  user_labels = {
    service  = "secops"
    domain   = "forwarders"
    severity = lower(local.ac.forwarder_resource_high.severity)
    priority = lower(local.ac.forwarder_resource_high.priority)
  }

  conditions {
    display_name = "Forwarder CPU usage > ${local.ac.forwarder_resource_high.cpu_threshold}%"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/Collector\"",
        length(local.ac.forwarder_resource_high.excluded_collector_ids) > 0 ? "resource.label.collector_id != one_of(${join(", ", [for id in local.ac.forwarder_resource_high.excluded_collector_ids : "\"${id}\""])})" : "",
        "metric.type = \"chronicle.googleapis.com/forwarder/container/cpu_used\"",
      ]))
      duration        = local.ac.forwarder_resource_high.duration
      comparison      = "COMPARISON_GT"
      threshold_value = local.ac.forwarder_resource_high.cpu_threshold
      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_MEAN"
        cross_series_reducer = "REDUCE_MEAN"
        group_by_fields      = ["resource.label.collector_id"]
      }
    }
  }

  conditions {
    display_name = "Forwarder memory usage > ${local.ac.forwarder_resource_high.memory_threshold}%"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/Collector\"",
        length(local.ac.forwarder_resource_high.excluded_collector_ids) > 0 ? "resource.label.collector_id != one_of(${join(", ", [for id in local.ac.forwarder_resource_high.excluded_collector_ids : "\"${id}\""])})" : "",
        "metric.type = \"chronicle.googleapis.com/forwarder/container/memory_used\"",
      ]))
      duration        = local.ac.forwarder_resource_high.duration
      comparison      = "COMPARISON_GT"
      threshold_value = local.ac.forwarder_resource_high.memory_threshold
      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_MEAN"
        cross_series_reducer = "REDUCE_MEAN"
        group_by_fields      = ["resource.label.collector_id"]
      }
    }
  }

  conditions {
    display_name = "Forwarder disk usage > ${local.ac.forwarder_resource_high.disk_threshold}%"
    condition_threshold {
      filter = join(" AND ", compact([
        "resource.type = \"chronicle.googleapis.com/Collector\"",
        length(local.ac.forwarder_resource_high.excluded_collector_ids) > 0 ? "resource.label.collector_id != one_of(${join(", ", [for id in local.ac.forwarder_resource_high.excluded_collector_ids : "\"${id}\""])})" : "",
        "metric.type = \"chronicle.googleapis.com/forwarder/container/disk_used\"",
      ]))
      duration        = local.ac.forwarder_resource_high.duration
      comparison      = "COMPARISON_GT"
      threshold_value = local.ac.forwarder_resource_high.disk_threshold
      aggregations {
        alignment_period     = "300s"
        per_series_aligner   = "ALIGN_MEAN"
        cross_series_reducer = "REDUCE_MEAN"
        group_by_fields      = ["resource.label.collector_id"]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "Legacy forwarder `$${resource.label.collector_id}` exceeded CPU (${local.ac.forwarder_resource_high.cpu_threshold}%), memory (${local.ac.forwarder_resource_high.memory_threshold}%), or disk (${local.ac.forwarder_resource_high.disk_threshold}%) thresholds for ${local.ac.forwarder_resource_high.duration}. Note: legacy forwarder EOL is January 1, 2027."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Chronicle API Quotas & Rate Limiting
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "api_quota_exceeded" {
  count                 = local.ac.api_quota_exceeded.enabled ? 1 : 0
  enabled               = local.ac.api_quota_exceeded.notifications_enabled
  project               = var.project_id
  display_name          = "Chronicle API - Consumer Quota Exceeded"
  combiner              = "OR"
  severity              = local.ac.api_quota_exceeded.severity
  notification_channels = local.resolved_channels.api_quota_exceeded
  user_labels = {
    service  = "secops"
    domain   = "api"
    severity = lower(local.ac.api_quota_exceeded.severity)
    priority = lower(local.ac.api_quota_exceeded.priority)
  }

  conditions {
    display_name = "Chronicle API consumer quota exceeded"
    condition_threshold {
      filter          = "resource.type = \"consumer_quota\" AND resource.label.service = \"chronicle.googleapis.com\" AND metric.type = \"serviceruntime.googleapis.com/quota/exceeded\""
      duration        = local.ac.api_quota_exceeded.duration
      comparison      = "COMPARISON_GT"
      threshold_value = 0
      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_COUNT_TRUE"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields = [
          "metric.label.quota_metric",
          "metric.label.limit_name",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "A `chronicle.googleapis.com` API quota was exceeded (`quota_metric`: `$${metric.label.quota_metric}`, `limit_name`: `$${metric.label.limit_name}`). This tracks API rate/allocation quotas rather than ingestion byte burst limits."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "api_429_rate" {
  count                 = local.ac.api_429_rate.enabled ? 1 : 0
  enabled               = local.ac.api_429_rate.notifications_enabled
  project               = var.project_id
  display_name          = "Chronicle API - High 429 Rate-Limit Errors"
  combiner              = "OR"
  severity              = local.ac.api_429_rate.severity
  notification_channels = local.resolved_channels.api_429_rate
  user_labels = {
    service  = "secops"
    domain   = "api"
    severity = lower(local.ac.api_429_rate.severity)
    priority = lower(local.ac.api_429_rate.priority)
  }

  conditions {
    display_name = "Chronicle API HTTP 429 rate > ${local.ac.api_429_rate.threshold} req/s for ${local.ac.api_429_rate.duration}"
    condition_threshold {
      filter          = "resource.type = \"consumed_api\" AND resource.label.service = \"chronicle.googleapis.com\" AND metric.type = \"serviceruntime.googleapis.com/api/request_count\" AND metric.label.response_code = \"429\""
      duration        = local.ac.api_429_rate.duration
      comparison      = "COMPARISON_GT"
      threshold_value = local.ac.api_429_rate.threshold
      aggregations {
        alignment_period     = "60s"
        per_series_aligner   = "ALIGN_RATE"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields      = local.ac.api_429_rate.group_by_method ? ["resource.label.method"] : []
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "HTTP 429 (`RESOURCE_EXHAUSTED`) responses on `chronicle.googleapis.com` (method: `$${resource.label.method}`) exceeded ${local.ac.api_429_rate.threshold} req/s for ${local.ac.api_429_rate.duration}. Check client retry backoff, burst ingestion limits, and API quota utilization."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Parameterized HA Clusters & Silent-Host Monitoring (SHM)
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "ha_cluster_silence" {
  for_each              = local.ac.ha_cluster_silence
  enabled               = each.value.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps HA Cluster Silent - ${each.key}"
  combiner              = "OR"
  severity              = each.value.severity
  notification_channels = local.ha_cluster_channels[each.key]
  user_labels = {
    service  = "secops"
    domain   = "ingestion"
    severity = lower(each.value.severity)
    priority = lower(each.value.priority)
  }

  conditions {
    display_name = "All members of HA cluster ${each.key} silent for ${each.value.duration}"
    condition_absent {
      filter   = "resource.type = \"chronicle.googleapis.com/Collector\" AND metric.type = \"chronicle.googleapis.com/ingestion/log/record_count\" AND metric.label.ingestion_source = one_of(${join(", ", [for s in each.value.ingestion_sources : "\"${s}\""])})"
      duration = each.value.duration
      aggregations {
        alignment_period     = each.value.alignment_period
        per_series_aligner   = "ALIGN_RATE"
        cross_series_reducer = "REDUCE_MEAN"
        group_by_fields      = ["metric.label.ingestion_source"]
      }
      trigger {
        percent = 100
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "All configured `ingestion_source` members of HA cluster `${each.key}` (${join(", ", each.value.ingestion_sources)}) stopped reporting logs for ${each.value.duration} (plus ${each.value.alignment_period} alignment window)."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "silent_hosts" {
  for_each              = local.ac.silent_hosts
  enabled               = each.value.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Silent Host - ${each.key}"
  combiner              = "OR"
  severity              = each.value.severity
  notification_channels = local.silent_host_channels[each.key]
  user_labels = {
    service  = "secops"
    domain   = "ingestion"
    severity = lower(each.value.severity)
    priority = lower(each.value.priority)
  }

  conditions {
    display_name = "Any host in ${each.key} silent for ${each.value.duration}"
    condition_absent {
      filter   = "resource.type = \"chronicle.googleapis.com/Collector\" AND metric.type = \"chronicle.googleapis.com/ingestion/log/record_count\" AND metric.label.ingestion_source = one_of(${join(", ", [for s in each.value.ingestion_sources : "\"${s}\""])})"
      duration = each.value.duration
      aggregations {
        alignment_period     = each.value.alignment_period
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields      = ["metric.label.ingestion_source"]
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
    content   = "Monitored host `ingestion_source` `$${metric.label.ingestion_source}` in group `${each.key}` has sent no logs for ${each.value.duration} (plus ${each.value.alignment_period} alignment window). Verify the host collector and ensure `chronicle_ingestion_label[\"ingestion_source\"]` is populated."
    mime_type = "text/markdown"
  }
}
