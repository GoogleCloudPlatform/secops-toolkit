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

# tfdoc:file:description Opt-in user-defined Cloud Logging metrics (incur custom metric billing; 6-week retention).

resource "google_logging_metric" "rule_execution_state" {
  count       = local.rule_state_metric_enabled ? 1 : 0
  project     = var.project_id
  name        = "secops/rule_execution_state_transitions"
  description = "Count of Google SecOps custom multi-event detection rule execution state transitions (DEFAULT, LIMITED, PAUSED) emitted as Cloud Audit System Events."
  filter      = trimspace(local.rule_state_base_filter)

  label_extractors = {
    execution_state = "EXTRACT(protoPayload.metadata.executionState)"
  }

  metric_descriptor {
    metric_kind = "DELTA"
    value_type  = "INT64"
    unit        = "1"
    labels {
      key         = "execution_state"
      value_type  = "STRING"
      description = "Target rule executionState (DEFAULT, LIMITED, or PAUSED)."
    }
  }
}

resource "google_logging_metric" "permission_denied" {
  count       = local.ac.vpc_sc_or_permission_denied.enabled ? 1 : 0
  project     = var.project_id
  name        = "secops/permission_denied"
  description = "Count of VPC Service Controls policy violations and Chronicle API PERMISSION_DENIED (status code 7) audit log entries."
  filter      = "log_id(\"cloudaudit.googleapis.com/policy\") OR (protoPayload.serviceName=\"chronicle.googleapis.com\" AND protoPayload.status.code=7)"

  label_extractors = {
    audit_stream = "REGEXP_EXTRACT(logName, \"logs/cloudaudit\\\\.googleapis\\\\.com%2F(.+)$\")"
  }

  metric_descriptor {
    metric_kind = "DELTA"
    value_type  = "INT64"
    unit        = "1"
    labels {
      key         = "audit_stream"
      value_type  = "STRING"
      description = "Cloud Audit Logs stream suffix (for example, policy, activity, or data_access)."
    }
  }
}

resource "google_logging_metric" "feed_activity_errors" {
  count   = local.ac.feed_activity_errors.enabled ? 1 : 0
  project = var.project_id
  name    = "secops/feed_activity_errors"
  # Scoped to a log bucket (default: _Default) so time series are emitted under
  # the logging_bucket monitored resource for chronicle.googleapis.com/LogType logs.
  bucket_name = coalesce(
    local.ac.feed_activity_errors.bucket_name,
    "projects/${var.project_id}/locations/global/buckets/_Default",
  )
  description = "Count of Google SecOps feed activity authorization (401/403) and non-retriable errors (Preview, BYOP) and optional STS transfer errors."
  filter      = local.feed_activity_log_filter

  label_extractors = {
    error_type = "EXTRACT(jsonPayload.errorDetails.errorType)"
  }

  metric_descriptor {
    metric_kind = "DELTA"
    value_type  = "INT64"
    unit        = "1"
    labels {
      key         = "error_type"
      value_type  = "STRING"
      description = "Error classification from chronicle.googleapis.com/ingestion_activity (empty for STS logs)."
    }
  }
}

resource "google_logging_metric" "soar_errors" {
  count       = local.soar_metric_enabled ? 1 : 0
  project     = var.project_id
  name        = "secops/soar_errors"
  description = "Count of Google SecOps SOAR operational log entries with severity ERROR or higher (Preview, Unified SecOps)."
  filter      = "resource.labels.namespace_name=\"chronicle-soar\" AND severity>=ERROR"

  label_extractors = {
    container_name = "EXTRACT(resource.labels.container_name)"
  }

  metric_descriptor {
    metric_kind = "DELTA"
    value_type  = "INT64"
    unit        = "1"
    labels {
      key         = "container_name"
      value_type  = "STRING"
      description = "SOAR service container (playbook, python, or etl)."
    }
  }
}
