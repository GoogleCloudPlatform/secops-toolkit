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

# tfdoc:file:description Cloud Monitoring dashboard and alerting using blueprints/secops-monitoring.

locals {
  monitoring_email_channels = [
    for email in var.monitoring_config.notification_emails : {
      display_name = "SecOps Notification email (${email})"
      type         = "email"
      labels = {
        email_address = email
      }
      enabled = true
    }
  ]

  monitoring_notification_channels = concat(
    local.monitoring_email_channels,
    var.monitoring_config.notification_channels,
  )

  # Default to silent mode (dashboard active, alerts disabled) until notification channels are configured.
  effective_notifications_enabled = coalesce(
    var.monitoring_config.notifications_enabled,
    length(local.monitoring_notification_channels) > 0,
  )

  monitoring_alerting_config = {
    secops_ingestion = merge(var.monitoring_config.alerting_config.secops_ingestion, {
      notifications_enabled = coalesce(
        var.monitoring_config.alerting_config.secops_ingestion.notifications_enabled,
        local.effective_notifications_enabled,
      )
    })
    ingestion_quota_rejection = merge(var.monitoring_config.alerting_config.ingestion_quota_rejection, {
      notifications_enabled = coalesce(
        var.monitoring_config.alerting_config.ingestion_quota_rejection.notifications_enabled,
        local.effective_notifications_enabled,
      )
    })
    forwarder_buffer_usage = merge(var.monitoring_config.alerting_config.forwarder_buffer_usage, {
      notifications_enabled = coalesce(
        var.monitoring_config.alerting_config.forwarder_buffer_usage.notifications_enabled,
        local.effective_notifications_enabled,
      )
    })
    secops_forwarder_silence = merge(var.monitoring_config.alerting_config.secops_forwarder_silence, {
      notifications_enabled = coalesce(
        var.monitoring_config.alerting_config.secops_forwarder_silence.notifications_enabled,
        local.effective_notifications_enabled,
      )
    })
    forwarder_log_type_silence = merge(var.monitoring_config.alerting_config.forwarder_log_type_silence, {
      notifications_enabled = coalesce(
        var.monitoring_config.alerting_config.forwarder_log_type_silence.notifications_enabled,
        local.effective_notifications_enabled,
      )
    })
    secops_normalized_events_drop = merge(var.monitoring_config.alerting_config.secops_normalized_events_drop, {
      notifications_enabled = coalesce(
        var.monitoring_config.alerting_config.secops_normalized_events_drop.notifications_enabled,
        local.effective_notifications_enabled,
      )
    })
    high_latency = merge(var.monitoring_config.alerting_config.high_latency, {
      notifications_enabled = coalesce(
        var.monitoring_config.alerting_config.high_latency.notifications_enabled,
        local.effective_notifications_enabled,
      )
    })
    high_error_rate = merge(var.monitoring_config.alerting_config.high_error_rate, {
      notifications_enabled = coalesce(
        var.monitoring_config.alerting_config.high_error_rate.notifications_enabled,
        local.effective_notifications_enabled,
      )
    })
    auth_failure = merge(var.monitoring_config.alerting_config.auth_failure, {
      notifications_enabled = coalesce(
        var.monitoring_config.alerting_config.auth_failure.notifications_enabled,
        local.effective_notifications_enabled,
      )
    })
    secops_ingestion_quota = merge(var.monitoring_config.alerting_config.secops_ingestion_quota, {
      notifications_enabled = coalesce(
        var.monitoring_config.alerting_config.secops_ingestion_quota.notifications_enabled,
        local.effective_notifications_enabled,
      )
    })
  }
}

module "secops_monitoring" {
  count      = var.monitoring_config.enabled ? 1 : 0
  source     = "../../blueprints/secops-monitoring"
  project_id = module.project.project_id
  monitoring_config = {
    deploy_dashboard      = var.monitoring_config.deploy_dashboard
    notification_channels = local.monitoring_notification_channels
  }
  alerting_config = local.monitoring_alerting_config
}
