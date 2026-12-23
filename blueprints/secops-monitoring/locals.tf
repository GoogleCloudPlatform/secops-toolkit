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

# tfdoc:file:description Shared locals for quota calculations, filters, and notification channel routing.

locals {
  ac = var.alerting_config
  mc = var.monitoring_config

  # Well-known non-forwarder collector_id values documented in
  # https://docs.cloud.google.com/chronicle/docs/ingestion/ingestion-notifications-for-health-metrics
  special_collector_ids = [
    "aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa", # S3, SQS, GCS, Azure Blob, 3P API, HTTP(S) files
    "aaaa1111-aaaa-1111-aaaa-1111aaaa1111", # Collection agents / Bindplane (Google Edition)
    "aaaa1111-aaaa-1111-aaaa-1111aaaa1112", # Bindplane Enterprise (Google Edition)
    "aaaa1111-aaaa-1111-aaaa-1111aaaa1113", # Bindplane Enterprise
    "aaaa1111-aaaa-1111-aaaa-1111aaaa1114", # Headless collector
    "aaaa1111-aaaa-1111-aaaa-1111aaaa1115", # Chronicle API
    "aaaa2222-aaaa-2222-aaaa-2222aaaa2222", # HTTPS Push (webhooks, Firehose, Pub/Sub)
    "aaaa3333-aaaa-3333-aaaa-3333aaaa3333", # Cloud Storage / Event Threat Detection
    "aaaa4444-aaaa-4444-aaaa-4444aaaa4444", # Azure Event Hub feeds
    "bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb", # Unstructured log entries API
    "cccccccc-cccc-cccc-cccc-cccccccccccc", # UDM events API
    "dddddddd-dddd-dddd-dddd-dddddddddddd", # Built-in internal integrations (e.g., Workspace)
    "eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee", # CreateEntities
    "ffffffff-ffff-ffff-ffff-ffffffffffff", # Third-party alerts synced as UDM events
  ]

  # Daily ingestion budget (TiB = 1024^4 preserves legacy default; TB = 10^12 matches decimal docs).
  quota_unit_is_decimal = local.ac.secops_ingestion_quota.quota_unit == "TB"
  bytes_per_tb_unit     = local.quota_unit_is_decimal ? 1000000000000 : 1099511627776
  bytes_per_gb_unit     = local.quota_unit_is_decimal ? 1000000000 : 1073741824
  daily_gb_unit_label   = local.quota_unit_is_decimal ? "GB" : "GiB"
  daily_threshold_bytes = floor((local.ac.secops_ingestion_quota.yearly_quota_tb * local.bytes_per_tb_unit) / 365)
  daily_threshold_gb    = format("%.2f", local.daily_threshold_bytes / local.bytes_per_gb_unit)

  # Channel maps: keep both legacy list-based channels and stable map-keyed channels.
  legacy_channel_names = [
    for _, channel in google_monitoring_notification_channel.channels : channel.name
  ]
  named_channel_map = {
    for k, channel in google_monitoring_notification_channel.named_channels : k => channel.name
  }
  all_channel_names = distinct(concat(
    local.legacy_channel_names,
    values(local.named_channel_map),
    local.mc.existing_notification_channels,
  ))

  # Default pool when neither per-alert, domain, priority, nor severity routing matches.
  default_routed_channels = length(local.mc.channel_routing.default) > 0 ? distinct([
    for ref in local.mc.channel_routing.default :
    lookup(local.named_channel_map, ref, ref)
  ]) : local.all_channel_names

  # Pre-compute resolved channels per domain, priority, and severity.
  domain_channels = {
    for domain, refs in local.mc.channel_routing.by_domain : domain => distinct([
      for ref in refs : lookup(local.named_channel_map, ref, ref)
    ]) if length(refs) > 0
  }
  priority_channels = {
    for prio, refs in local.mc.channel_routing.by_priority : prio => distinct([
      for ref in refs : lookup(local.named_channel_map, ref, ref)
    ]) if length(refs) > 0
  }
  severity_channels = {
    for sev, refs in local.mc.channel_routing.by_severity : sev => distinct([
      for ref in refs : lookup(local.named_channel_map, ref, ref)
    ]) if length(refs) > 0
  }

  # Alert routing metadata (domain, priority, and severity) for scalar alerts.
  alert_routes = {
    secops_ingestion               = { domain = "ingestion", priority = local.ac.secops_ingestion.priority, severity = local.ac.secops_ingestion.severity, override = local.ac.secops_ingestion.notification_channels }
    ingestion_quota_rejection      = { domain = "ingestion", priority = local.ac.ingestion_quota_rejection.priority, severity = local.ac.ingestion_quota_rejection.severity, override = local.ac.ingestion_quota_rejection.notification_channels }
    secops_ingestion_quota         = { domain = "ingestion", priority = local.ac.secops_ingestion_quota.priority, severity = local.ac.secops_ingestion_quota.severity, override = local.ac.secops_ingestion_quota.notification_channels }
    forwarder_buffer_usage         = { domain = "forwarders", priority = local.ac.forwarder_buffer_usage.priority, severity = local.ac.forwarder_buffer_usage.severity, override = local.ac.forwarder_buffer_usage.notification_channels }
    secops_forwarder_silence       = { domain = "forwarders", priority = local.ac.secops_forwarder_silence.priority, severity = local.ac.secops_forwarder_silence.severity, override = local.ac.secops_forwarder_silence.notification_channels }
    forwarder_log_type_silence     = { domain = "forwarders", priority = local.ac.forwarder_log_type_silence.priority, severity = local.ac.forwarder_log_type_silence.severity, override = local.ac.forwarder_log_type_silence.notification_channels }
    secops_normalized_events_drop  = { domain = "normalization", priority = local.ac.secops_normalized_events_drop.priority, severity = local.ac.secops_normalized_events_drop.severity, override = local.ac.secops_normalized_events_drop.notification_channels }
    high_latency                   = { domain = "api", priority = local.ac.high_latency.priority, severity = local.ac.high_latency.severity, override = local.ac.high_latency.notification_channels }
    high_error_rate                = { domain = "api", priority = local.ac.high_error_rate.priority, severity = local.ac.high_error_rate.severity, override = local.ac.high_error_rate.notification_channels }
    auth_failure                   = { domain = "api", priority = local.ac.auth_failure.priority, severity = local.ac.auth_failure.severity, override = local.ac.auth_failure.notification_channels }
    cmek_instance_unhealthy        = { domain = "compliance", priority = local.ac.cmek_instance_unhealthy.priority, severity = local.ac.cmek_instance_unhealthy.severity, override = local.ac.cmek_instance_unhealthy.notification_channels }
    outofband_feed_unhealthy       = { domain = "feeds", priority = local.ac.outofband_feed_unhealthy.priority, severity = local.ac.outofband_feed_unhealthy.severity, override = local.ac.outofband_feed_unhealthy.notification_channels }
    https_push_feed_unhealthy      = { domain = "feeds", priority = local.ac.https_push_feed_unhealthy.priority, severity = local.ac.https_push_feed_unhealthy.severity, override = local.ac.https_push_feed_unhealthy.notification_channels }
    azure_event_hub_unhealthy      = { domain = "feeds", priority = local.ac.azure_event_hub_unhealthy.priority, severity = local.ac.azure_event_hub_unhealthy.severity, override = local.ac.azure_event_hub_unhealthy.notification_channels }
    native_gcp_ingestion_unhealthy = { domain = "feeds", priority = local.ac.native_gcp_ingestion_unhealthy.priority, severity = local.ac.native_gcp_ingestion_unhealthy.severity, override = local.ac.native_gcp_ingestion_unhealthy.notification_channels }
    native_workspace_unhealthy     = { domain = "feeds", priority = local.ac.native_workspace_unhealthy.priority, severity = local.ac.native_workspace_unhealthy.severity, override = local.ac.native_workspace_unhealthy.notification_channels }
    ingestion_source_unhealthy     = { domain = "ingestion", priority = local.ac.ingestion_source_unhealthy.priority, severity = local.ac.ingestion_source_unhealthy.severity, override = local.ac.ingestion_source_unhealthy.notification_channels }
    outofband_backlog_growing      = { domain = "feeds", priority = local.ac.outofband_backlog_growing.priority, severity = local.ac.outofband_backlog_growing.severity, override = local.ac.outofband_backlog_growing.notification_channels }
    normalizer_unhealthy           = { domain = "normalization", priority = local.ac.normalizer_unhealthy.priority, severity = local.ac.normalizer_unhealthy.severity, override = local.ac.normalizer_unhealthy.notification_channels }
    parser_failure_rate            = { domain = "normalization", priority = local.ac.parser_failure_rate.priority, severity = local.ac.parser_failure_rate.severity, override = local.ac.parser_failure_rate.notification_channels }
    event_validation_failure_rate  = { domain = "normalization", priority = local.ac.event_validation_failure_rate.priority, severity = local.ac.event_validation_failure_rate.severity, override = local.ac.event_validation_failure_rate.notification_channels }
    agent_exporter_refused         = { domain = "agents", priority = local.ac.agent_exporter_refused.priority, severity = local.ac.agent_exporter_refused.severity, override = local.ac.agent_exporter_refused.notification_channels }
    agent_exporter_queue_high      = { domain = "agents", priority = local.ac.agent_exporter_queue_high.priority, severity = local.ac.agent_exporter_queue_high.severity, override = local.ac.agent_exporter_queue_high.notification_channels }
    agent_silence                  = { domain = "agents", priority = local.ac.agent_silence.priority, severity = local.ac.agent_silence.severity, override = local.ac.agent_silence.notification_channels }
    pipeline_high_latency          = { domain = "pipelines", priority = local.ac.pipeline_high_latency.priority, severity = local.ac.pipeline_high_latency.severity, override = local.ac.pipeline_high_latency.notification_channels }
    pipeline_drop_rate             = { domain = "pipelines", priority = local.ac.pipeline_drop_rate.priority, severity = local.ac.pipeline_drop_rate.severity, override = local.ac.pipeline_drop_rate.notification_channels }
    forwarder_log_drops            = { domain = "forwarders", priority = local.ac.forwarder_log_drops.priority, severity = local.ac.forwarder_log_drops.severity, override = local.ac.forwarder_log_drops.notification_channels }
    forwarder_heartbeat_stale      = { domain = "forwarders", priority = local.ac.forwarder_heartbeat_stale.priority, severity = local.ac.forwarder_heartbeat_stale.severity, override = local.ac.forwarder_heartbeat_stale.notification_channels }
    forwarder_resource_high        = { domain = "forwarders", priority = local.ac.forwarder_resource_high.priority, severity = local.ac.forwarder_resource_high.severity, override = local.ac.forwarder_resource_high.notification_channels }
    api_quota_exceeded             = { domain = "api", priority = local.ac.api_quota_exceeded.priority, severity = local.ac.api_quota_exceeded.severity, override = local.ac.api_quota_exceeded.notification_channels }
    api_429_rate                   = { domain = "api", priority = local.ac.api_429_rate.priority, severity = local.ac.api_429_rate.severity, override = local.ac.api_429_rate.notification_channels }
    rule_execution_limited         = { domain = "rules", priority = local.ac.rule_execution_state.limited_priority, severity = local.ac.rule_execution_state.limited_severity, override = length(local.ac.rule_execution_state.limited_channels) > 0 ? local.ac.rule_execution_state.limited_channels : local.ac.rule_execution_state.notification_channels }
    rule_execution_paused          = { domain = "rules", priority = local.ac.rule_execution_state.paused_priority, severity = local.ac.rule_execution_state.paused_severity, override = length(local.ac.rule_execution_state.paused_channels) > 0 ? local.ac.rule_execution_state.paused_channels : local.ac.rule_execution_state.notification_channels }
    rule_execution_state_metric    = { domain = "rules", priority = local.ac.rule_execution_state.paused_priority, severity = local.ac.rule_execution_state.paused_severity, override = local.ac.rule_execution_state.notification_channels }
    rule_deleted_or_disabled       = { domain = "governance", priority = local.ac.rule_deleted_or_disabled.priority, severity = local.ac.rule_deleted_or_disabled.severity, override = local.ac.rule_deleted_or_disabled.notification_channels }
    feed_or_parser_deleted         = { domain = "governance", priority = local.ac.feed_or_parser_deleted.priority, severity = local.ac.feed_or_parser_deleted.severity, override = local.ac.feed_or_parser_deleted.notification_channels }
    datarbac_scope_changed         = { domain = "governance", priority = local.ac.datarbac_scope_changed.priority, severity = local.ac.datarbac_scope_changed.severity, override = local.ac.datarbac_scope_changed.notification_channels }
    project_iam_policy_changed     = { domain = "governance", priority = local.ac.project_iam_policy_changed.priority, severity = local.ac.project_iam_policy_changed.severity, override = local.ac.project_iam_policy_changed.notification_channels }
    kms_key_disabled_or_destroyed  = { domain = "compliance", priority = local.ac.kms_key_disabled_or_destroyed.priority, severity = local.ac.kms_key_disabled_or_destroyed.severity, override = local.ac.kms_key_disabled_or_destroyed.notification_channels }
    vpc_sc_or_permission_denied    = { domain = "governance", priority = local.ac.vpc_sc_or_permission_denied.priority, severity = local.ac.vpc_sc_or_permission_denied.severity, override = local.ac.vpc_sc_or_permission_denied.notification_channels }
    feed_activity_errors           = { domain = "feeds", priority = local.ac.feed_activity_errors.priority, severity = local.ac.feed_activity_errors.severity, override = local.ac.feed_activity_errors.notification_channels }
    soar_errors                    = { domain = "soar", priority = local.ac.soar_errors.priority, severity = local.ac.soar_errors.severity, override = local.ac.soar_errors.notification_channels }
    soar_etl_errors                = { domain = "soar", priority = local.ac.soar_etl_errors.priority, severity = local.ac.soar_etl_errors.severity, override = local.ac.soar_etl_errors.notification_channels }
  }

  # Precedence: per-alert override > by_domain > by_priority > by_severity > default > all channels.
  resolved_channels = {
    for k, r in local.alert_routes : k => (
      length(r.override) > 0
      ? distinct([for ref in r.override : lookup(local.named_channel_map, ref, ref)])
      : (
        contains(keys(local.domain_channels), r.domain)
        ? local.domain_channels[r.domain]
        : (
          contains(keys(local.priority_channels), lower(r.priority))
          ? local.priority_channels[lower(r.priority)]
          : (
            contains(keys(local.severity_channels), lower(r.severity))
            ? local.severity_channels[lower(r.severity)]
            : local.default_routed_channels
          )
        )
      )
    )
  }

  ha_cluster_channels = {
    for k, c in local.ac.ha_cluster_silence : k => (
      length(c.notification_channels) > 0
      ? distinct([for ref in c.notification_channels : lookup(local.named_channel_map, ref, ref)])
      : lookup(local.domain_channels, "ingestion", lookup(local.priority_channels, lower(c.priority), lookup(local.severity_channels, lower(c.severity), local.default_routed_channels)))
    )
  }

  silent_host_channels = {
    for k, h in local.ac.silent_hosts : k => (
      length(h.notification_channels) > 0
      ? distinct([for ref in h.notification_channels : lookup(local.named_channel_map, ref, ref)])
      : lookup(local.domain_channels, "ingestion", lookup(local.priority_channels, lower(h.priority), lookup(local.severity_channels, lower(h.severity), local.default_routed_channels)))
    )
  }

  # Feature flags for Cloud Logging resources.
  rule_state_log_alert_enabled = local.ac.rule_execution_state.enabled && contains(["log_alert", "both"], local.ac.rule_execution_state.mode)
  rule_state_metric_enabled    = local.ac.rule_execution_state.enabled && contains(["metric", "both"], local.ac.rule_execution_state.mode)
  soar_metric_enabled          = local.ac.soar_errors.enabled || local.ac.soar_etl_errors.enabled

  uses_logging = (
    local.ac.rule_execution_state.enabled ||
    local.ac.rule_deleted_or_disabled.enabled ||
    local.ac.feed_or_parser_deleted.enabled ||
    local.ac.datarbac_scope_changed.enabled ||
    local.ac.project_iam_policy_changed.enabled ||
    local.ac.kms_key_disabled_or_destroyed.enabled ||
    local.ac.vpc_sc_or_permission_denied.enabled ||
    local.ac.feed_activity_errors.enabled ||
    local.soar_metric_enabled
  )

  # PromQL selector helpers for existing alerts.
  secops_ingestion_quota_selector = (
    local.ac.secops_ingestion.quota_type != null
    ? ",quota_type=\"${local.ac.secops_ingestion.quota_type}\""
    : ""
  )
  quota_rejection_type_selector = (
    length(local.ac.ingestion_quota_rejection.quota_types) > 0
    ? ",quota_type=~\"${join("|", local.ac.ingestion_quota_rejection.quota_types)}\""
    : ""
  )
  norm_drop_exclude_selector = (
    length(local.ac.secops_normalized_events_drop.excluded_log_types) > 0
    ? ",log_type!~\"${join("|", local.ac.secops_normalized_events_drop.excluded_log_types)}\""
    : ""
  )
  parser_fail_exclude_lt_selector = (
    length(local.ac.parser_failure_rate.excluded_log_types) > 0
    ? ",log_type!~\"${join("|", local.ac.parser_failure_rate.excluded_log_types)}\""
    : ""
  )
  event_val_exclude_lt_selector = (
    length(local.ac.event_validation_failure_rate.excluded_log_types) > 0
    ? ",log_type!~\"${join("|", local.ac.event_validation_failure_rate.excluded_log_types)}\""
    : ""
  )
  agent_queue_exclude_selector = (
    length(local.ac.agent_exporter_queue_high.excluded_collector_ids) > 0
    ? ",collector_id!~\"${join("|", local.ac.agent_exporter_queue_high.excluded_collector_ids)}\""
    : ""
  )
  fwd_hb_exclude_selector = (
    length(local.ac.forwarder_heartbeat_stale.excluded_collector_ids) > 0
    ? ",collector_id!~\"${join("|", local.ac.forwarder_heartbeat_stale.excluded_collector_ids)}\""
    : ""
  )

  # Monitoring filter helpers.
  forwarder_silence_excluded_ids = length(local.ac.secops_forwarder_silence.included_collector_ids) > 0 ? [] : distinct(concat(
    local.ac.secops_forwarder_silence.exclude_special_collector_ids ? local.special_collector_ids : [],
    local.ac.secops_forwarder_silence.excluded_collector_ids,
  ))
  forwarder_lt_silence_excluded_ids = distinct(concat(
    local.ac.forwarder_log_type_silence.exclude_special_collector_ids ? local.special_collector_ids : [],
    local.ac.forwarder_log_type_silence.excluded_collector_ids,
  ))

  forwarder_buffer_filter = join(" AND ", compact([
    "resource.type = \"chronicle.googleapis.com/Collector\"",
    "metric.type = \"chronicle.googleapis.com/forwarder/buffer_used\"",
    length(local.ac.forwarder_buffer_usage.input_types) > 0 ? "metric.label.input_type = one_of(${join(", ", [for t in local.ac.forwarder_buffer_usage.input_types : "\"${t}\""])})" : "",
    length(local.ac.forwarder_buffer_usage.buffer_types) > 0 ? "metric.label.buffer_type = one_of(${join(", ", [for t in local.ac.forwarder_buffer_usage.buffer_types : "\"${t}\""])})" : "",
  ]))

  forwarder_silence_filter = join(" AND ", compact([
    "resource.type = \"chronicle.googleapis.com/Collector\"",
    length(local.ac.secops_forwarder_silence.included_collector_ids) > 0 ? "resource.label.collector_id = one_of(${join(", ", [for id in local.ac.secops_forwarder_silence.included_collector_ids : "\"${id}\""])})" : "",
    length(local.forwarder_silence_excluded_ids) > 0 ? "resource.label.collector_id != one_of(${join(", ", [for id in local.forwarder_silence_excluded_ids : "\"${id}\""])})" : "",
    "metric.type = \"chronicle.googleapis.com/ingestion/log/record_count\"",
  ]))

  forwarder_lt_silence_filter = join(" AND ", compact([
    "resource.type = \"chronicle.googleapis.com/Collector\"",
    length(local.forwarder_lt_silence_excluded_ids) > 0 ? "resource.label.collector_id != one_of(${join(", ", [for id in local.forwarder_lt_silence_excluded_ids : "\"${id}\""])})" : "",
    length(local.ac.forwarder_log_type_silence.included_log_types) > 0 ? "resource.label.log_type = one_of(${join(", ", [for lt in local.ac.forwarder_log_type_silence.included_log_types : "\"${lt}\""])})" : "",
    length(local.ac.forwarder_log_type_silence.excluded_log_types) > 0 ? "resource.label.log_type != one_of(${join(", ", [for lt in local.ac.forwarder_log_type_silence.excluded_log_types : "\"${lt}\""])})" : "",
    "metric.type = \"chronicle.googleapis.com/ingestion/log/record_count\"",
  ]))

  high_latency_filter = join(" AND ", compact([
    "resource.type = \"consumed_api\"",
    "resource.label.service = \"chronicle.googleapis.com\"",
    length(local.ac.high_latency.excluded_methods) > 0 ? "resource.label.method != one_of(${join(", ", [for m in local.ac.high_latency.excluded_methods : "\"${m}\""])})" : "",
    "metric.type = \"serviceruntime.googleapis.com/api/request_latencies\"",
  ]))

  # Cloud Logging filters for Tier 2 alerts.
  rule_state_base_filter = <<-EOT
    log_id("cloudaudit.googleapis.com/system_event")
    protoPayload.serviceName="chronicle.googleapis.com"
    protoPayload.methodName="google.cloud.chronicle.v1.RuleService.UpdateRuleExecutionState"
  EOT

  rule_deleted_exempt_clause = length(local.ac.rule_deleted_or_disabled.exempted_principals) > 0 ? join("\n", [
    for p in local.ac.rule_deleted_or_disabled.exempted_principals :
    "NOT (protoPayload.authenticationInfo.principalEmail=\"${p}\" OR protoPayload.authenticationInfo.principalSubject=\"${p}\")"
  ]) : ""

  feed_parser_exempt_clause = length(local.ac.feed_or_parser_deleted.exempted_principals) > 0 ? join("\n", [
    for p in local.ac.feed_or_parser_deleted.exempted_principals :
    "NOT (protoPayload.authenticationInfo.principalEmail=\"${p}\" OR protoPayload.authenticationInfo.principalSubject=\"${p}\")"
  ]) : ""

  datarbac_exempt_clause = length(local.ac.datarbac_scope_changed.exempted_principals) > 0 ? join("\n", [
    for p in local.ac.datarbac_scope_changed.exempted_principals :
    "NOT (protoPayload.authenticationInfo.principalEmail=\"${p}\" OR protoPayload.authenticationInfo.principalSubject=\"${p}\")"
  ]) : ""

  iam_exempt_clause = length(local.ac.project_iam_policy_changed.exempted_principals) > 0 ? join("\n", [
    for p in local.ac.project_iam_policy_changed.exempted_principals :
    "NOT (protoPayload.authenticationInfo.principalEmail=\"${p}\" OR protoPayload.authenticationInfo.principalSubject=\"${p}\")"
  ]) : ""

  # Live ingestion_activity jsonPayload uses camelCase and omits proto3 false defaults (such as isRetriable=false).
  feed_activity_chronicle_clause = "(log_id(\"chronicle.googleapis.com/ingestion_activity\") AND (jsonPayload.httpStatusCode=(401 OR 403) OR jsonPayload.errorDetails.errorType=(\"AUTHENTICATION_ERROR\" OR \"AUTHORIZATION_ERROR\") OR (jsonPayload.errorDetails.errorType:* AND NOT jsonPayload.errorDetails.isRetriable=true)))"
  feed_activity_sts_clause       = "(resource.type=\"storage_transfer_job\" AND log_id(\"storagetransfer.googleapis.com/transfer_activity\") AND severity>=ERROR)"
  feed_activity_log_filter = (
    local.ac.feed_activity_errors.include_sts
    ? "${local.feed_activity_chronicle_clause} OR ${local.feed_activity_sts_clause}"
    : local.feed_activity_chronicle_clause
  )
}
