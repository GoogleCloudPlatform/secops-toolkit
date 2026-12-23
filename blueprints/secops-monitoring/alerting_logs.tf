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

# tfdoc:file:description Tier 2 Cloud Logging alert policies (audit logs, rule guardrails, and opt-in operational log metrics).

# ------------------------------------------------------------------------------
# Detection Rules - Guardrail Execution State Transitions (SYSTEM_EVENT, free)
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "rule_execution_limited" {
  count = local.rule_state_log_alert_enabled ? 1 : 0
  enabled = coalesce(
    local.ac.rule_execution_state.limited_notifications_enabled,
    local.ac.rule_execution_state.notifications_enabled,
  )
  project               = var.project_id
  display_name          = "SecOps Detection Rule Transitioned to LIMITED"
  combiner              = "OR"
  severity              = local.ac.rule_execution_state.limited_severity
  notification_channels = local.resolved_channels.rule_execution_limited
  user_labels = {
    service  = "secops"
    domain   = "rules"
    severity = lower(local.ac.rule_execution_state.limited_severity)
    priority = lower(local.ac.rule_execution_state.limited_priority)
  }

  conditions {
    display_name = "Custom multi-event rule entered LIMITED state"
    condition_matched_log {
      filter = "${trimspace(local.rule_state_base_filter)}\nprotoPayload.metadata.executionState=\"LIMITED\""
      label_extractors = {
        rule_display_name        = "EXTRACT(protoPayload.metadata.displayName)"
        execution_state          = "EXTRACT(protoPayload.metadata.executionState)"
        previous_execution_state = "EXTRACT(protoPayload.metadata.previousExecutionState)"
        transition_reason        = "EXTRACT(protoPayload.metadata.transitionReason)"
        rule_resource            = "EXTRACT(protoPayload.resourceName)"
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = ["OPENED"]
    notification_rate_limit {
      period = local.ac.rule_execution_state.notification_rate_limit
    }
  }

  documentation {
    content   = "Rule **`$${log.extracted_label.rule_display_name}`** transitioned from `$${log.extracted_label.previous_execution_state}` to **`LIMITED`**.\n\n- **Resource**: `$${log.extracted_label.rule_resource}`\n- **Reason**: $${log.extracted_label.transition_reason}\n\nLimited rules run at lower priority and are not guaranteed to succeed. If performance does not improve within 3 days, the rule is automatically paused. Note: direct log-based alert policies are capped at 20 new alerts/day and 2/min; set `rule_execution_state.mode = \"metric\"` (or `\"both\"`) for high-volume or multi-project setups."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "rule_execution_paused" {
  count = local.rule_state_log_alert_enabled ? 1 : 0
  enabled = coalesce(
    local.ac.rule_execution_state.paused_notifications_enabled,
    local.ac.rule_execution_state.notifications_enabled,
  )
  project               = var.project_id
  display_name          = "SecOps Detection Rule Transitioned to PAUSED"
  combiner              = "OR"
  severity              = local.ac.rule_execution_state.paused_severity
  notification_channels = local.resolved_channels.rule_execution_paused
  user_labels = {
    service  = "secops"
    domain   = "rules"
    severity = lower(local.ac.rule_execution_state.paused_severity)
    priority = lower(local.ac.rule_execution_state.paused_priority)
  }

  conditions {
    display_name = "Custom multi-event rule entered PAUSED state"
    condition_matched_log {
      filter = "${trimspace(local.rule_state_base_filter)}\nprotoPayload.metadata.executionState=\"PAUSED\""
      label_extractors = {
        rule_display_name        = "EXTRACT(protoPayload.metadata.displayName)"
        execution_state          = "EXTRACT(protoPayload.metadata.executionState)"
        previous_execution_state = "EXTRACT(protoPayload.metadata.previousExecutionState)"
        transition_reason        = "EXTRACT(protoPayload.metadata.transitionReason)"
        rule_resource            = "EXTRACT(protoPayload.resourceName)"
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = ["OPENED"]
    notification_rate_limit {
      period = local.ac.rule_execution_state.notification_rate_limit
    }
  }

  documentation {
    content   = "Rule **`$${log.extracted_label.rule_display_name}`** transitioned from `$${log.extracted_label.previous_execution_state}` to **`PAUSED`**.\n\n- **Resource**: `$${log.extracted_label.rule_resource}`\n- **Reason**: $${log.extracted_label.transition_reason}\n\nLive scheduled execution is halted even though the deployment's `enabled` flag remains `true`. Optimize the rule and save a new revision to reset it to `DEFAULT` (changing `runFrequency` alone does not reset `PAUSED`), then run a non-alerting retrohunt to backfill the gap."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "rule_execution_state_metric" {
  count                 = local.rule_state_metric_enabled ? 1 : 0
  enabled               = local.ac.rule_execution_state.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Detection Rule Degraded (LIMITED or PAUSED)"
  combiner              = "OR"
  severity              = local.ac.rule_execution_state.paused_severity
  notification_channels = local.resolved_channels.rule_execution_state_metric
  user_labels = {
    service  = "secops"
    domain   = "rules"
    severity = lower(local.ac.rule_execution_state.paused_severity)
    priority = lower(local.ac.rule_execution_state.paused_priority)
  }

  conditions {
    display_name = "Rule transitions to LIMITED or PAUSED > ${local.ac.rule_execution_state.metric_threshold}"
    condition_threshold {
      filter          = "resource.type = \"audited_resource\" AND metric.type = \"logging.googleapis.com/user/${google_logging_metric.rule_execution_state[0].name}\" AND metric.label.execution_state = one_of(\"LIMITED\", \"PAUSED\")"
      duration        = "0s"
      comparison      = "COMPARISON_GT"
      threshold_value = local.ac.rule_execution_state.metric_threshold
      aggregations {
        alignment_period     = local.ac.rule_execution_state.metric_alignment_period
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields = [
          "metric.label.execution_state",
        ]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "One or more custom multi-event detection rules transitioned to `$${metric.label.execution_state}` in the last ${local.ac.rule_execution_state.metric_alignment_period}. Query Logs Explorer for `log_id(\"cloudaudit.googleapis.com/system_event\") AND protoPayload.methodName=\"google.cloud.chronicle.v1.RuleService.UpdateRuleExecutionState\"` to identify affected rule names and transition reasons."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Platform Governance & Security (Admin Activity audit logs, free)
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "rule_deleted_or_disabled" {
  count                 = local.ac.rule_deleted_or_disabled.enabled ? 1 : 0
  enabled               = local.ac.rule_deleted_or_disabled.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Detection Rule Deleted, Disabled, or Archived"
  combiner              = "OR"
  severity              = local.ac.rule_deleted_or_disabled.severity
  notification_channels = local.resolved_channels.rule_deleted_or_disabled
  user_labels = {
    service  = "secops"
    domain   = "governance"
    severity = lower(local.ac.rule_deleted_or_disabled.severity)
    priority = lower(local.ac.rule_deleted_or_disabled.priority)
  }

  conditions {
    display_name = "Rule deleted, archived, or live/alerting flag disabled"
    condition_matched_log {
      filter = join("\n", compact([
        "log_id(\"cloudaudit.googleapis.com/activity\")",
        "protoPayload.serviceName=\"chronicle.googleapis.com\"",
        "(protoPayload.methodName=~\"\\\\.RuleService\\\\.DeleteRule$\" OR (protoPayload.methodName=~\"\\\\.RuleService\\\\.UpdateRuleDeployment$\" AND protoPayload.response:* AND ((protoPayload.request.updateMask=~\"enabled\" AND NOT protoPayload.response.enabled=true) OR (protoPayload.request.updateMask=~\"alerting\" AND NOT protoPayload.response.alerting=true) OR (protoPayload.request.updateMask=~\"archived\" AND protoPayload.response.archived=true))))",
        local.rule_deleted_exempt_clause,
      ]))
      label_extractors = {
        method_name   = "EXTRACT(protoPayload.methodName)"
        principal     = "EXTRACT(protoPayload.authenticationInfo.principalEmail)"
        resource_name = "EXTRACT(protoPayload.resourceName)"
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = ["OPENED"]
    notification_rate_limit {
      period = local.ac.rule_deleted_or_disabled.notification_rate_limit
    }
  }

  documentation {
    content   = "A Google SecOps detection rule was deleted, disabled, silenced, or archived.\n\n- **Method**: `$${log.extracted_label.method_name}`\n- **Principal**: `$${log.extracted_label.principal}`\n- **Resource**: `$${log.extracted_label.resource_name}`\n\nAdd expected Detection-as-Code automation service accounts to `rule_deleted_or_disabled.exempted_principals` to suppress planned CI/CD changes."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "feed_or_parser_deleted" {
  count                 = local.ac.feed_or_parser_deleted.enabled ? 1 : 0
  enabled               = local.ac.feed_or_parser_deleted.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Feed or Parser Deleted or Disabled"
  combiner              = "OR"
  severity              = local.ac.feed_or_parser_deleted.severity
  notification_channels = local.resolved_channels.feed_or_parser_deleted
  user_labels = {
    service  = "secops"
    domain   = "governance"
    severity = lower(local.ac.feed_or_parser_deleted.severity)
    priority = lower(local.ac.feed_or_parser_deleted.priority)
  }

  conditions {
    display_name = "Feed or parser deleted, disabled, or deactivated"
    condition_matched_log {
      filter = join("\n", compact([
        "log_id(\"cloudaudit.googleapis.com/activity\")",
        "protoPayload.serviceName=\"chronicle.googleapis.com\"",
        "protoPayload.methodName=~\"\\\\.(DeleteFeed|DisableFeed|DeleteParser|DeactivateParser|DeleteParserExtension)$\"",
        local.feed_parser_exempt_clause,
      ]))
      label_extractors = {
        method_name   = "EXTRACT(protoPayload.methodName)"
        principal     = "EXTRACT(protoPayload.authenticationInfo.principalEmail)"
        resource_name = "EXTRACT(protoPayload.resourceName)"
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = ["OPENED"]
    notification_rate_limit {
      period = local.ac.feed_or_parser_deleted.notification_rate_limit
    }
  }

  documentation {
    content   = "A Google SecOps feed, parser, or parser extension was deleted, disabled, or deactivated.\n\n- **Method**: `$${log.extracted_label.method_name}`\n- **Principal**: `$${log.extracted_label.principal}`\n- **Resource**: `$${log.extracted_label.resource_name}`"
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "datarbac_scope_changed" {
  count                 = local.ac.datarbac_scope_changed.enabled ? 1 : 0
  enabled               = local.ac.datarbac_scope_changed.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Data RBAC Scope or Label Changed"
  combiner              = "OR"
  severity              = local.ac.datarbac_scope_changed.severity
  notification_channels = local.resolved_channels.datarbac_scope_changed
  user_labels = {
    service  = "secops"
    domain   = "governance"
    severity = lower(local.ac.datarbac_scope_changed.severity)
    priority = lower(local.ac.datarbac_scope_changed.priority)
  }

  conditions {
    display_name = "Data RBAC scope or label created, updated, or deleted"
    condition_matched_log {
      filter = join("\n", compact([
        "log_id(\"cloudaudit.googleapis.com/activity\")",
        "protoPayload.serviceName=\"chronicle.googleapis.com\"",
        "protoPayload.methodName=~\"\\\\.(Create|Update|Delete)DataAccess(Scope|Label)$\"",
        local.datarbac_exempt_clause,
      ]))
      label_extractors = {
        method_name   = "EXTRACT(protoPayload.methodName)"
        principal     = "EXTRACT(protoPayload.authenticationInfo.principalEmail)"
        resource_name = "EXTRACT(protoPayload.resourceName)"
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = ["OPENED"]
    notification_rate_limit {
      period = local.ac.datarbac_scope_changed.notification_rate_limit
    }
  }

  documentation {
    content   = "A Google SecOps Data RBAC scope or label was modified.\n\n- **Method**: `$${log.extracted_label.method_name}`\n- **Principal**: `$${log.extracted_label.principal}`\n- **Resource**: `$${log.extracted_label.resource_name}`"
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "project_iam_policy_changed" {
  count                 = local.ac.project_iam_policy_changed.enabled ? 1 : 0
  enabled               = local.ac.project_iam_policy_changed.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Project IAM Policy Changed"
  combiner              = "OR"
  severity              = local.ac.project_iam_policy_changed.severity
  notification_channels = local.resolved_channels.project_iam_policy_changed
  user_labels = {
    service  = "secops"
    domain   = "governance"
    severity = lower(local.ac.project_iam_policy_changed.severity)
    priority = lower(local.ac.project_iam_policy_changed.priority)
  }

  conditions {
    display_name = "SetIamPolicy executed on the SecOps project"
    condition_matched_log {
      filter = join("\n", compact([
        "log_id(\"cloudaudit.googleapis.com/activity\")",
        "resource.type=\"project\"",
        "protoPayload.serviceName=\"cloudresourcemanager.googleapis.com\"",
        "protoPayload.methodName=\"SetIamPolicy\"",
        local.iam_exempt_clause,
      ]))
      label_extractors = {
        principal     = "EXTRACT(protoPayload.authenticationInfo.principalEmail)"
        resource_name = "EXTRACT(protoPayload.resourceName)"
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = ["OPENED"]
    notification_rate_limit {
      period = local.ac.project_iam_policy_changed.notification_rate_limit
    }
  }

  documentation {
    content   = "The IAM policy on the Google SecOps project (`$${log.extracted_label.resource_name}`) was updated by `$${log.extracted_label.principal}`. Inspect `protoPayload.serviceData.policyDelta` in Logs Explorer. Exempt your IaC deployment service account via `project_iam_policy_changed.exempted_principals` if desired."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "kms_key_disabled_or_destroyed" {
  count                 = local.ac.kms_key_disabled_or_destroyed.enabled ? 1 : 0
  enabled               = local.ac.kms_key_disabled_or_destroyed.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Cloud KMS Key Version Disabled or Scheduled for Destruction"
  combiner              = "OR"
  severity              = local.ac.kms_key_disabled_or_destroyed.severity
  notification_channels = local.resolved_channels.kms_key_disabled_or_destroyed
  user_labels = {
    service  = "secops"
    domain   = "compliance"
    severity = lower(local.ac.kms_key_disabled_or_destroyed.severity)
    priority = lower(local.ac.kms_key_disabled_or_destroyed.priority)
  }

  conditions {
    display_name = "Cloud KMS key version disabled or scheduled for destruction"
    condition_matched_log {
      filter = join("\n", [
        "log_id(\"cloudaudit.googleapis.com/activity\")",
        "resource.type=\"cloudkms_cryptokeyversion\"",
        "protoPayload.serviceName=\"cloudkms.googleapis.com\"",
        "(protoPayload.methodName=\"DestroyCryptoKeyVersion\" OR (protoPayload.methodName=\"UpdateCryptoKeyVersion\" AND protoPayload.request.cryptoKeyVersion.state=\"DISABLED\"))",
      ])
      label_extractors = {
        method_name   = "EXTRACT(protoPayload.methodName)"
        principal     = "EXTRACT(protoPayload.authenticationInfo.principalEmail)"
        resource_name = "EXTRACT(protoPayload.resourceName)"
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = ["OPENED"]
    notification_rate_limit {
      period = local.ac.kms_key_disabled_or_destroyed.notification_rate_limit
    }
  }

  documentation {
    content   = "A Cloud KMS key version in this project was disabled or scheduled for destruction.\n\n- **Method**: `$${log.extracted_label.method_name}`\n- **Principal**: `$${log.extracted_label.principal}`\n- **Key version**: `$${log.extracted_label.resource_name}`\n\nDisabling or destroying any active or previous CMEK key version backing Google SecOps makes historical data inaccessible and can lead to permanent data loss."
    mime_type = "text/markdown"
  }
}

# ------------------------------------------------------------------------------
# Opt-in Log-Based Metric Alerts (VPC-SC, Preview Feed Activity, Preview SOAR)
# ------------------------------------------------------------------------------

resource "google_monitoring_alert_policy" "vpc_sc_or_permission_denied" {
  count                 = local.ac.vpc_sc_or_permission_denied.enabled ? 1 : 0
  enabled               = local.ac.vpc_sc_or_permission_denied.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps VPC-SC Violations or Permission Denied Spike"
  combiner              = "OR"
  severity              = local.ac.vpc_sc_or_permission_denied.severity
  notification_channels = local.resolved_channels.vpc_sc_or_permission_denied
  user_labels = {
    service  = "secops"
    domain   = "governance"
    severity = lower(local.ac.vpc_sc_or_permission_denied.severity)
    priority = lower(local.ac.vpc_sc_or_permission_denied.priority)
  }

  conditions {
    display_name = "VPC-SC violations or Chronicle PERMISSION_DENIED > ${local.ac.vpc_sc_or_permission_denied.threshold}"
    condition_threshold {
      filter          = "resource.type = one_of(\"audited_resource\", \"global\", \"gcs_bucket\", \"bigquery_dataset\", \"bigquery_project\", \"secretmanager.googleapis.com/Secret\") AND metric.type = \"logging.googleapis.com/user/${google_logging_metric.permission_denied[0].name}\""
      duration        = local.ac.vpc_sc_or_permission_denied.duration
      comparison      = "COMPARISON_GT"
      threshold_value = local.ac.vpc_sc_or_permission_denied.threshold
      aggregations {
        alignment_period     = local.ac.vpc_sc_or_permission_denied.alignment_period
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields      = ["metric.label.audit_stream"]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "More than ${local.ac.vpc_sc_or_permission_denied.threshold} VPC Service Controls violations or `chronicle.googleapis.com` `PERMISSION_DENIED` events occurred (stream: `$${metric.label.audit_stream}`). Inspect `cloudaudit.googleapis.com/policy` and `protoPayload.status.code=7` in Logs Explorer."
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "feed_activity_errors" {
  count                 = local.ac.feed_activity_errors.enabled ? 1 : 0
  enabled               = local.ac.feed_activity_errors.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps Feed Activity Auth or Non-Retriable Errors"
  combiner              = "OR"
  severity              = local.ac.feed_activity_errors.severity
  notification_channels = local.resolved_channels.feed_activity_errors
  user_labels = {
    service  = "secops"
    domain   = "feeds"
    severity = lower(local.ac.feed_activity_errors.severity)
    priority = lower(local.ac.feed_activity_errors.priority)
  }

  conditions {
    display_name = "Feed activity errors > ${local.ac.feed_activity_errors.threshold}"
    condition_threshold {
      filter          = "resource.type = \"logging_bucket\" AND metric.type = \"logging.googleapis.com/user/${google_logging_metric.feed_activity_errors[0].name}\""
      duration        = local.ac.feed_activity_errors.duration
      comparison      = "COMPARISON_GT"
      threshold_value = local.ac.feed_activity_errors.threshold
      aggregations {
        alignment_period     = local.ac.feed_activity_errors.alignment_period
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields      = ["metric.label.error_type"]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "More than ${local.ac.feed_activity_errors.threshold} feed activity authorization (401/403), non-retriable, or STS transfer errors occurred (`error_type`: `$${metric.label.error_type}`). Inspect `log_id(\"chronicle.googleapis.com/ingestion_activity\")` (and `storagetransfer.googleapis.com/transfer_activity` for static feeds) in Logs Explorer. (Preview, BYOP-only.)"
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "soar_errors" {
  count                 = local.ac.soar_errors.enabled ? 1 : 0
  enabled               = local.ac.soar_errors.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps SOAR Operational Errors"
  combiner              = "OR"
  severity              = local.ac.soar_errors.severity
  notification_channels = local.resolved_channels.soar_errors
  user_labels = {
    service  = "secops"
    domain   = "soar"
    severity = lower(local.ac.soar_errors.severity)
    priority = lower(local.ac.soar_errors.priority)
  }

  conditions {
    display_name = "SOAR (${join("/", local.ac.soar_errors.containers)}) ERROR logs > ${local.ac.soar_errors.threshold}"
    condition_threshold {
      filter          = "resource.type = \"k8s_container\" AND metric.type = \"logging.googleapis.com/user/${google_logging_metric.soar_errors[0].name}\" AND metric.label.container_name = one_of(${join(", ", [for c in local.ac.soar_errors.containers : "\"${c}\""])})"
      duration        = local.ac.soar_errors.duration
      comparison      = "COMPARISON_GT"
      threshold_value = local.ac.soar_errors.threshold
      aggregations {
        alignment_period     = local.ac.soar_errors.alignment_period
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields      = ["metric.label.container_name"]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "More than ${local.ac.soar_errors.threshold} SOAR `ERROR+` log entries occurred in container `$${metric.label.container_name}`. Inspect `resource.labels.namespace_name=\"chronicle-soar\" AND severity>=ERROR` in Logs Explorer and review the Response Health Hub in Google SecOps. (Preview, Unified SecOps.)"
    mime_type = "text/markdown"
  }
}

resource "google_monitoring_alert_policy" "soar_etl_errors" {
  count                 = local.ac.soar_etl_errors.enabled ? 1 : 0
  enabled               = local.ac.soar_etl_errors.notifications_enabled
  project               = var.project_id
  display_name          = "SecOps SOAR ETL Errors"
  combiner              = "OR"
  severity              = local.ac.soar_etl_errors.severity
  notification_channels = local.resolved_channels.soar_etl_errors
  user_labels = {
    service  = "secops"
    domain   = "soar"
    severity = lower(local.ac.soar_etl_errors.severity)
    priority = lower(local.ac.soar_etl_errors.priority)
  }

  conditions {
    display_name = "SOAR ETL ERROR logs > ${local.ac.soar_etl_errors.threshold}"
    condition_threshold {
      filter          = "resource.type = \"k8s_container\" AND metric.type = \"logging.googleapis.com/user/${google_logging_metric.soar_errors[0].name}\" AND metric.label.container_name = \"etl\""
      duration        = local.ac.soar_etl_errors.duration
      comparison      = "COMPARISON_GT"
      threshold_value = local.ac.soar_etl_errors.threshold
      aggregations {
        alignment_period     = local.ac.soar_etl_errors.alignment_period
        per_series_aligner   = "ALIGN_SUM"
        cross_series_reducer = "REDUCE_SUM"
        group_by_fields      = ["metric.label.container_name"]
      }
    }
  }

  alert_strategy {
    auto_close           = local.mc.default_auto_close
    notification_prompts = local.mc.default_notification_prompts
  }

  documentation {
    content   = "More than ${local.ac.soar_etl_errors.threshold} SOAR ETL `ERROR+` log entries occurred. ETL failures can delay alert/case ingestion into SOAR. Inspect `resource.labels.namespace_name=\"chronicle-soar\" AND resource.labels.container_name=\"etl\" AND severity>=ERROR` in Logs Explorer. (Preview, Unified SecOps.)"
    mime_type = "text/markdown"
  }
}
