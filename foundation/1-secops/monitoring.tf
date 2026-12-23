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

# tfdoc:file:description Cloud Monitoring dashboards and alerting using blueprints/secops-monitoring.

locals {
  monitoring_ac = var.monitoring_config.alerting_config

  monitoring_needs_logging = var.monitoring_config.enabled && (
    local.monitoring_ac.rule_execution_state.enabled ||
    local.monitoring_ac.rule_deleted_or_disabled.enabled ||
    local.monitoring_ac.feed_or_parser_deleted.enabled ||
    local.monitoring_ac.datarbac_scope_changed.enabled ||
    local.monitoring_ac.project_iam_policy_changed.enabled ||
    local.monitoring_ac.kms_key_disabled_or_destroyed.enabled ||
    local.monitoring_ac.vpc_sc_or_permission_denied.enabled ||
    local.monitoring_ac.feed_activity_errors.enabled ||
    local.monitoring_ac.soar_errors.enabled ||
    local.monitoring_ac.soar_etl_errors.enabled
  )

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

  # Default to silent mode (dashboards active, alerts disabled) until notification channels are configured.
  effective_notifications_enabled = coalesce(
    var.monitoring_config.notifications_enabled,
    (
      length(local.monitoring_notification_channels) +
      length(var.monitoring_config.notification_channels_by_key) +
      length(var.monitoring_config.existing_notification_channels)
    ) > 0,
  )

  monitoring_alerting_config = merge(
    {
      for k, v in local.monitoring_ac : k => merge(v, {
        notifications_enabled = coalesce(
          v.notifications_enabled,
          local.effective_notifications_enabled,
        )
      }) if !contains(["ha_cluster_silence", "silent_hosts"], k)
    },
    {
      ha_cluster_silence = {
        for k, v in local.monitoring_ac.ha_cluster_silence : k => merge(v, {
          notifications_enabled = coalesce(
            v.notifications_enabled,
            local.effective_notifications_enabled,
          )
        })
      }
      silent_hosts = {
        for k, v in local.monitoring_ac.silent_hosts : k => merge(v, {
          notifications_enabled = coalesce(
            v.notifications_enabled,
            local.effective_notifications_enabled,
          )
        })
      }
    },
  )
}

module "secops_monitoring" {
  count      = var.monitoring_config.enabled ? 1 : 0
  source     = "../../blueprints/secops-monitoring"
  project_id = module.project.project_id
  monitoring_config = {
    deploy_dashboard               = var.monitoring_config.deploy_dashboard
    deploy_platform_dashboard      = var.monitoring_config.deploy_platform_dashboard
    default_auto_close             = var.monitoring_config.default_auto_close
    default_notification_prompts   = var.monitoring_config.default_notification_prompts
    notification_channels          = local.monitoring_notification_channels
    notification_channels_by_key   = var.monitoring_config.notification_channels_by_key
    existing_notification_channels = var.monitoring_config.existing_notification_channels
    channel_routing                = var.monitoring_config.channel_routing
  }
  alerting_config = local.monitoring_alerting_config
}
