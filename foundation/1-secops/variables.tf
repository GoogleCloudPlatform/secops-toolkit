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

variable "_tests" {
  description = "Dummy variable populated by tests pipeline."
  type        = bool
  default     = false
}

variable "audit_logs_config" {
  description = "Cloud Audit Logs Data Access configuration for chronicle.googleapis.com on the SecOps project."
  type = object({
    enabled          = optional(bool, true)
    admin_read       = optional(bool, true)
    data_read        = optional(bool, true)
    data_write       = optional(bool, true)
    exempted_members = optional(list(string), [])
  })
  nullable = false
  default  = {}
}

variable "automation_config" {
  description = "Optional Day-2 CI/CD automation service accounts and Workload Identity Federation (WIF) configuration for SecOps Toolkit pipelines."
  type = object({
    enabled = optional(bool, false)
    pipelines = optional(map(object({
      enabled          = optional(bool, true)
      name             = optional(string)
      display_name     = optional(string)
      description      = optional(string)
      roles            = optional(list(string), [])
      wif_principals   = optional(list(string), [])
      wif_repositories = optional(list(string), [])
      })), {
      detection_as_code = {
        enabled      = true
        name         = "secops-dac"
        display_name = "SecOps Detection-as-Code"
        description  = "CI/CD service account for Detection-as-Code pipeline."
        roles        = ["SecOpsDetectionAsCode", "roles/chronicle.globalDataAccess"]
      }
      parsers_as_code = {
        enabled      = true
        name         = "secops-pac"
        display_name = "SecOps Parsers-as-Code"
        description  = "CI/CD service account for Parsers-as-Code pipeline."
        roles        = ["SecOpsOnboardingEngineer"]
      }
      response_as_code = {
        enabled      = true
        name         = "secops-rac"
        display_name = "SecOps Response-as-Code"
        description  = "CI/CD service account for Response-as-Code pipeline."
        roles        = ["SecOpsResponseAsCode"]
      }
      dashboards_as_code = {
        enabled      = true
        name         = "secops-dashboards"
        display_name = "SecOps Dashboards-as-Code"
        description  = "CI/CD service account for Dashboards-as-Code pipeline."
        roles        = ["SecOpsDetectionEngineer"]
      }
    })
    wif_config = optional(object({
      enabled               = optional(bool, false)
      pool_id               = optional(string, "secops-cicd")
      pool_display_name     = optional(string, "SecOps CI/CD Pool")
      pool_description      = optional(string, "Workload Identity Pool for SecOps Toolkit Day-2 pipelines.")
      provider_id           = optional(string, "github")
      provider_display_name = optional(string, "GitHub Actions")
      provider_description  = optional(string, "OIDC Workload Identity Provider for SecOps Toolkit pipelines.")
      provider_template     = optional(string, "github")
      issuer_uri            = optional(string)
      allowed_audiences     = optional(list(string), [])
      attribute_condition   = optional(string)
      attribute_mapping     = optional(map(string), {})
      existing_pool_name    = optional(string)
    }), {})
  })
  nullable = false
  default  = {}

  validation {
    condition = (
      !var.automation_config.wif_config.enabled ||
      var.automation_config.wif_config.existing_pool_name != null ||
      var.automation_config.wif_config.issuer_uri != null ||
      contains(["github", "gitlab", "terraform"], coalesce(var.automation_config.wif_config.provider_template, ""))
    )
    error_message = "When automation_config.wif_config.enabled is true without existing_pool_name, provide issuer_uri or set provider_template to one of: github, gitlab, terraform."
  }
}

variable "factories_config" {
  description = "Paths to YAML factory files and definitions for SecOps rules, reference lists, and data tables. Leave paths null to skip deploying starter content."
  type = object({
    rules                = optional(string)
    rules_defs           = optional(string)
    reference_lists      = optional(string)
    reference_lists_defs = optional(string)
    data_tables          = optional(string)
    data_tables_defs     = optional(string)
  })
  nullable = false
  default  = {}
}

variable "gcs_ingestion_bucket_config" {
  description = "Optional Cloud Storage staging bucket for batch and third-party log ingestion feeds, with optional per-stage CMEK encryption."
  type = object({
    enabled            = optional(bool, false)
    name               = optional(string)
    location           = optional(string)
    storage_class      = optional(string, "STANDARD")
    lifecycle_age_days = optional(number, 30)
    force_destroy      = optional(bool, false)
    versioning         = optional(bool, false)
    kms_key_id         = optional(string)
    labels             = optional(map(string), {})
    readers            = optional(list(string), [])
    writers            = optional(list(string), [])
  })
  nullable = false
  default  = {}
}

variable "iam" {
  description = "IAM configuration in {PRINCIPAL => {roles => [ROLES], scopes => [SCOPES]}} format. Supports predefined roles, custom role names from data/custom_roles, and optional Data RBAC scopes."
  type = map(object({
    roles  = list(string)
    scopes = optional(list(string), [])
  }))
  default  = {}
  nullable = false

  validation {
    condition = alltrue([
      for principal, _ in var.iam :
      can(regex("^(user|group|serviceAccount|domain|principal|principalSet):", principal))
    ])
    error_message = "Every key in var.iam must be a valid IAM principal starting with user:, group:, serviceAccount:, domain:, principal:, or principalSet:."
  }

  validation {
    condition = alltrue([
      for _, cfg in var.iam : (
        length(coalesce(cfg.scopes, [])) == 0 ||
        !anytrue([
          for role in cfg.roles :
          contains(["SecOpsSOCAnalyst", "SecOpsDetectionEngineer", "SecOpsOnboardingEngineer"], role)
        ])
      )
    ])
    error_message = "Data RBAC scopes can only be paired with scoped or composable roles (for example, SecOpsScopedSOCAnalyst, SecOpsScopedDetectionEngineer, SecOpsScopedOnboardingEngineer, SecOpsSOAR*, SecOpsDetectionAsCode, or roles/chronicle.restrictedDataAccess), not unscoped global custom roles."
  }
}

variable "ingestion_api_config" {
  description = "Dedicated Google SecOps Ingestion API service accounts bound to the SecOpsIngestionAPI custom role, with optional Secret Manager JSON key storage."
  type = object({
    enabled = optional(bool, true)
    service_accounts = optional(map(object({
      name                     = optional(string)
      display_name             = optional(string)
      description              = optional(string, "Google SecOps Ingestion API service account.")
      create_key               = optional(bool, false)
      kms_key_id               = optional(string)
      secret_accessors         = optional(list(string), [])
      token_creator_principals = optional(list(string), [])
      wif_principals           = optional(list(string), [])
      })), {
      default = {
        name         = "secops-ingestion-api"
        display_name = "SecOps Ingestion API"
      }
    })
  })
  nullable = false
  default  = {}
}

variable "monitoring_config" {
  description = "Cloud Monitoring dashboard, notification channels, and alerting configuration delegated to blueprints/secops-monitoring. Enabled by default in silent mode (dashboard active, alerts disabled until channels are configured)."
  type = object({
    enabled                      = optional(bool, true)
    deploy_dashboard             = optional(bool, true)
    deploy_platform_dashboard    = optional(bool, true)
    default_auto_close           = optional(string, "604800s")
    default_notification_prompts = optional(list(string), ["OPENED", "CLOSED"])
    notifications_enabled        = optional(bool)
    notification_emails          = optional(list(string), [])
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
    alerting_config = optional(object({
      secops_ingestion = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
        threshold             = optional(number, 80)
        duration              = optional(string, "600s")
        quota_type            = optional(string)
        severity              = optional(string, "WARNING")
        priority              = optional(string, "high")
        notification_channels = optional(list(string), [])
      }), {})
      ingestion_quota_rejection = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
        duration              = optional(string, "300s")
        quota_types           = optional(list(string), [])
        severity              = optional(string, "CRITICAL")
        priority              = optional(string, "high")
        notification_channels = optional(list(string), [])
      }), {})
      secops_ingestion_quota = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
        yearly_quota_tb       = optional(number, 1)
        quota_unit            = optional(string, "TiB")
        severity              = optional(string, "WARNING")
        priority              = optional(string, "high")
        notification_channels = optional(list(string), [])
      }), {})
      forwarder_buffer_usage = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
        threshold             = optional(number, 80)
        input_types           = optional(list(string), [])
        buffer_types          = optional(list(string), [])
        severity              = optional(string, "WARNING")
        priority              = optional(string, "low")
        notification_channels = optional(list(string), [])
      }), {})
      secops_forwarder_silence = optional(object({
        enabled                       = optional(bool, true)
        notifications_enabled         = optional(bool)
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
        notifications_enabled         = optional(bool)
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
        notifications_enabled = optional(bool)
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
        notifications_enabled = optional(bool)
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
        notifications_enabled = optional(bool)
        threshold             = optional(number, 0.1)
        duration              = optional(string, "300s")
        group_by_method       = optional(bool, true)
        severity              = optional(string, "WARNING")
        priority              = optional(string, "medium")
        notification_channels = optional(list(string), [])
      }), {})
      auth_failure = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
        threshold             = optional(number, 0.1)
        duration              = optional(string, "300s")
        alignment_period      = optional(string, "60s")
        group_by_method       = optional(bool, true)
        severity              = optional(string, "WARNING")
        priority              = optional(string, "medium")
        notification_channels = optional(list(string), [])
      }), {})
      cmek_instance_unhealthy = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
        duration              = optional(string, "300s")
        severity              = optional(string, "CRITICAL")
        priority              = optional(string, "high")
        notification_channels = optional(list(string), [])
      }), {})
      outofband_feed_unhealthy = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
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
        notifications_enabled = optional(bool)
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
        notifications_enabled = optional(bool)
        duration              = optional(string, "1800s")
        states                = optional(list(string), [])
        excluded_feed_names   = optional(list(string), [])
        severity              = optional(string, "WARNING")
        priority              = optional(string, "medium")
        notification_channels = optional(list(string), [])
      }), {})
      native_gcp_ingestion_unhealthy = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
        duration              = optional(string, "1800s")
        states                = optional(list(string), [])
        excluded_log_types    = optional(list(string), [])
        severity              = optional(string, "WARNING")
        priority              = optional(string, "medium")
        notification_channels = optional(list(string), [])
      }), {})
      native_workspace_unhealthy = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
        duration              = optional(string, "1800s")
        states                = optional(list(string), [])
        excluded_log_types    = optional(list(string), [])
        severity              = optional(string, "WARNING")
        priority              = optional(string, "medium")
        notification_channels = optional(list(string), [])
      }), {})
      ingestion_source_unhealthy = optional(object({
        enabled               = optional(bool, false)
        notifications_enabled = optional(bool)
        duration              = optional(string, "1800s")
        states                = optional(list(string), [])
        excluded_log_types    = optional(list(string), [])
        severity              = optional(string, "WARNING")
        priority              = optional(string, "low")
        notification_channels = optional(list(string), [])
      }), {})
      outofband_backlog_growing = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
        file_count_threshold  = optional(number, 0)
        duration              = optional(string, "3600s")
        excluded_feed_names   = optional(list(string), [])
        severity              = optional(string, "WARNING")
        priority              = optional(string, "low")
        notification_channels = optional(list(string), [])
      }), {})
      normalizer_unhealthy = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
        duration              = optional(string, "1800s")
        states                = optional(list(string), [])
        excluded_log_types    = optional(list(string), [])
        severity              = optional(string, "WARNING")
        priority              = optional(string, "medium")
        notification_channels = optional(list(string), [])
      }), {})
      parser_failure_rate = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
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
        notifications_enabled = optional(bool)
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
        notifications_enabled  = optional(bool)
        duration               = optional(string, "300s")
        excluded_collector_ids = optional(list(string), [])
        severity               = optional(string, "WARNING")
        priority               = optional(string, "medium")
        notification_channels  = optional(list(string), [])
      }), {})
      agent_exporter_queue_high = optional(object({
        enabled                = optional(bool, true)
        notifications_enabled  = optional(bool)
        threshold              = optional(number, 80)
        duration               = optional(string, "900s")
        excluded_collector_ids = optional(list(string), [])
        severity               = optional(string, "WARNING")
        priority               = optional(string, "low")
        notification_channels  = optional(list(string), [])
      }), {})
      agent_silence = optional(object({
        enabled                = optional(bool, true)
        notifications_enabled  = optional(bool)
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
        notifications_enabled = optional(bool)
        threshold_ms          = optional(number, 5000)
        duration              = optional(string, "600s")
        severity              = optional(string, "WARNING")
        priority              = optional(string, "low")
        notification_channels = optional(list(string), [])
      }), {})
      pipeline_drop_rate = optional(object({
        enabled               = optional(bool, false)
        notifications_enabled = optional(bool)
        threshold             = optional(number, 90)
        min_logs              = optional(number, 100)
        duration              = optional(string, "1800s")
        severity              = optional(string, "WARNING")
        priority              = optional(string, "low")
        notification_channels = optional(list(string), [])
      }), {})
      forwarder_log_drops = optional(object({
        enabled                = optional(bool, false)
        notifications_enabled  = optional(bool)
        duration               = optional(string, "300s")
        excluded_reasons       = optional(list(string), ["regex"])
        excluded_collector_ids = optional(list(string), [])
        severity               = optional(string, "WARNING")
        priority               = optional(string, "low")
        notification_channels  = optional(list(string), [])
      }), {})
      forwarder_heartbeat_stale = optional(object({
        enabled                = optional(bool, false)
        notifications_enabled  = optional(bool)
        max_age_seconds        = optional(number, 1800)
        duration               = optional(string, "300s")
        excluded_collector_ids = optional(list(string), [])
        severity               = optional(string, "WARNING")
        priority               = optional(string, "low")
        notification_channels  = optional(list(string), [])
      }), {})
      forwarder_resource_high = optional(object({
        enabled                = optional(bool, false)
        notifications_enabled  = optional(bool)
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
        notifications_enabled = optional(bool)
        duration              = optional(string, "60s")
        severity              = optional(string, "ERROR")
        priority              = optional(string, "high")
        notification_channels = optional(list(string), [])
      }), {})
      api_429_rate = optional(object({
        enabled               = optional(bool, true)
        notifications_enabled = optional(bool)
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
        notifications_enabled = optional(bool)
        severity              = optional(string, "CRITICAL")
        priority              = optional(string, "high")
        notification_channels = optional(list(string), [])
      })), {})
      silent_hosts = optional(map(object({
        ingestion_sources     = list(string)
        duration              = optional(string, "3600s")
        alignment_period      = optional(string, "300s")
        notifications_enabled = optional(bool)
        severity              = optional(string, "WARNING")
        priority              = optional(string, "low")
        notification_channels = optional(list(string), [])
      })), {})
      rule_execution_state = optional(object({
        enabled                       = optional(bool, true)
        notifications_enabled         = optional(bool)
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
        notifications_enabled   = optional(bool)
        exempted_principals     = optional(list(string), [])
        notification_rate_limit = optional(string, "300s")
        severity                = optional(string, "WARNING")
        priority                = optional(string, "medium")
        notification_channels   = optional(list(string), [])
      }), {})
      feed_or_parser_deleted = optional(object({
        enabled                 = optional(bool, false)
        notifications_enabled   = optional(bool)
        exempted_principals     = optional(list(string), [])
        notification_rate_limit = optional(string, "300s")
        severity                = optional(string, "WARNING")
        priority                = optional(string, "medium")
        notification_channels   = optional(list(string), [])
      }), {})
      datarbac_scope_changed = optional(object({
        enabled                 = optional(bool, false)
        notifications_enabled   = optional(bool)
        exempted_principals     = optional(list(string), [])
        notification_rate_limit = optional(string, "300s")
        severity                = optional(string, "WARNING")
        priority                = optional(string, "medium")
        notification_channels   = optional(list(string), [])
      }), {})
      project_iam_policy_changed = optional(object({
        enabled                 = optional(bool, true)
        notifications_enabled   = optional(bool)
        exempted_principals     = optional(list(string), [])
        notification_rate_limit = optional(string, "300s")
        severity                = optional(string, "WARNING")
        priority                = optional(string, "medium")
        notification_channels   = optional(list(string), [])
      }), {})
      kms_key_disabled_or_destroyed = optional(object({
        enabled                 = optional(bool, false)
        notifications_enabled   = optional(bool)
        notification_rate_limit = optional(string, "300s")
        severity                = optional(string, "CRITICAL")
        priority                = optional(string, "high")
        notification_channels   = optional(list(string), [])
      }), {})
      vpc_sc_or_permission_denied = optional(object({
        enabled               = optional(bool, false)
        notifications_enabled = optional(bool)
        threshold             = optional(number, 10)
        alignment_period      = optional(string, "300s")
        duration              = optional(string, "300s")
        severity              = optional(string, "WARNING")
        priority              = optional(string, "medium")
        notification_channels = optional(list(string), [])
      }), {})
      feed_activity_errors = optional(object({
        enabled               = optional(bool, false)
        notifications_enabled = optional(bool)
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
        notifications_enabled = optional(bool)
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
        notifications_enabled = optional(bool)
        threshold             = optional(number, 5)
        alignment_period      = optional(string, "300s")
        duration              = optional(string, "300s")
        severity              = optional(string, "ERROR")
        priority              = optional(string, "high")
        notification_channels = optional(list(string), [])
      }), {})
    }), {})
  })
  nullable = false
  default  = {}
}

variable "project_id" {
  description = "Existing Google Cloud project ID linked to the Google SecOps instance (output from Stage 0)."
  type        = string
}

variable "regions" {
  description = "Region definitions used for Secret Manager regional secret storage and optional GCS staging bucket."
  type = object({
    primary   = string
    secondary = string
  })
  default = {
    primary   = "europe-west1"
    secondary = "europe-west4"
  }
}

variable "secops_bigquery_export" {
  description = "Optional Google SecOps BigQuery export settings for UDM events, detections, IoC matches, and entity graph data."
  type = object({
    enabled                  = optional(bool, true)
    big_query_export_package = optional(string)
    entity_graph_settings = optional(object({
      enabled        = bool
      retention_days = number
    }))
    ioc_matches_settings = optional(object({
      enabled        = bool
      retention_days = number
    }))
    rule_detections_settings = optional(object({
      enabled        = bool
      retention_days = number
    }))
    udm_events_aggregates_settings = optional(object({
      enabled        = bool
      retention_days = number
    }))
    udm_events_settings = optional(object({
      enabled        = bool
      retention_days = number
    }))
  })
  default = null

  validation {
    condition = (
      var.secops_bigquery_export == null ||
      var.secops_bigquery_export.big_query_export_package == null ||
      contains([
        "BIG_QUERY_EXPORT_PACKAGE_BYOBQ",
        "BIG_QUERY_EXPORT_PACKAGE_ADVANCED",
      ], var.secops_bigquery_export.big_query_export_package)
    )
    error_message = "big_query_export_package must be BIG_QUERY_EXPORT_PACKAGE_BYOBQ or BIG_QUERY_EXPORT_PACKAGE_ADVANCED."
  }
}

variable "secops_case_close_definitions" {
  description = "Map of SecOps SOAR case close definitions to provision."
  type = map(object({
    close_reason = string
    root_cause   = string
  }))
  nullable = false
  default  = {}

  validation {
    condition = alltrue([
      for _, v in var.secops_case_close_definitions : contains([
        "MALICIOUS",
        "NOT_MALICIOUS",
        "MAINTENANCE",
        "INCONCLUSIVE",
      ], v.close_reason)
    ])
    error_message = "Invalid close_reason. Allowed values are: MALICIOUS, NOT_MALICIOUS, MAINTENANCE, INCONCLUSIVE."
  }
}

variable "secops_case_stages" {
  description = "Map of SecOps SOAR case stage definitions to provision."
  type = map(object({
    display_name = string
    order        = number
  }))
  nullable = false
  default  = {}
}

variable "secops_case_tags" {
  description = "Map of SecOps SOAR case tag definitions to provision."
  type = map(object({
    display_name      = string
    can_be_case_title = optional(bool, false)
    comparison_type   = string
    match_criteria    = string
    priority          = number
    value             = string
    property_name     = optional(string)
  }))
  nullable = false
  default  = {}

  validation {
    condition = alltrue([
      for _, v in var.secops_case_tags : contains([
        "EXACT",
        "START_WITH",
        "CONTAIN",
        "ENDS_WITH",
      ], v.comparison_type)
    ])
    error_message = "Invalid comparison_type. Allowed values are: EXACT, START_WITH, CONTAIN, ENDS_WITH."
  }

  validation {
    condition = alltrue([
      for _, v in var.secops_case_tags : contains([
        "BY_VENDOR",
        "BY_PRODUCT",
        "BY_RULE_GENERATOR",
        "BY_ENTITY_PROPERTY_NAME",
        "DATA_DRIVEN",
        "SYSTEM",
      ], v.match_criteria)
    ])
    error_message = "Invalid match_criteria. Allowed values are: BY_VENDOR, BY_PRODUCT, BY_RULE_GENERATOR, BY_ENTITY_PROPERTY_NAME, DATA_DRIVEN, SYSTEM."
  }
}

variable "secops_custom_lists" {
  description = "Optional map of SecOps SOAR custom list entries (blocklists, allowlists, or playbook reference entries)."
  type = map(object({
    category          = string
    entity_identifier = string
    environments      = optional(list(string), ["Default Environment"])
  }))
  nullable = false
  default  = {}
}

variable "secops_custom_logtypes" {
  description = "Map of custom SIEM LogType IDs to their configurations. Custom log types are create-only and cannot be updated or deleted after creation."
  type = map(object({
    log_type_label    = string
    display_name      = string
    product_source    = string
    is_custom         = optional(bool, true)
    has_custom_parser = optional(bool, true)
  }))
  nullable = false
  default  = {}

  validation {
    condition = alltrue([
      for _, v in var.secops_custom_logtypes : can(regex("^[A-Z0-9_]+_CUSTOM$", v.log_type_label))
    ])
    error_message = "Every log_type_label must consist of uppercase letters, numbers, and underscores, and end with '_CUSTOM' (for example, 'FIREWALL_LOGS_CUSTOM')."
  }

  validation {
    condition = alltrue([
      for _, v in var.secops_custom_logtypes : can(regex(" Custom$", v.product_source))
    ])
    error_message = "Every product_source must end with ' Custom' (for example, 'Internal Firewall Appliance Custom')."
  }
}

variable "secops_data_rbac_config" {
  description = "SecOps Data RBAC labels and scopes configuration."
  type = object({
    labels = optional(map(object({
      description = string
      label_id    = string
      udm_query   = string
    })), {})
    scopes = optional(map(object({
      description = string
      scope_id    = string
      allowed_data_access_labels = optional(list(object({
        data_access_label = optional(string)
        log_type          = optional(string)
        asset_namespace   = optional(string)
        ingestion_label = optional(object({
          ingestion_label_key   = string
          ingestion_label_value = optional(string)
        }))
      })), [])
      denied_data_access_labels = optional(list(object({
        data_access_label = optional(string)
        log_type          = optional(string)
        asset_namespace   = optional(string)
        ingestion_label = optional(object({
          ingestion_label_key   = string
          ingestion_label_value = optional(string)
        }))
      })), [])
    })), {})
  })
  nullable = false
  default  = {}
}

variable "secops_envs" {
  description = "Map of SecOps SOAR environments to provision. Optional fields fall back to built-in defaults if omitted."
  type = map(object({
    display_name        = string
    description         = optional(string, "")
    aliases             = optional(list(string), [])
    contact             = optional(string, "")
    contact_email       = optional(string, "")
    contact_phone       = optional(string, "")
    retention_duration  = optional(number, 12)
    instance_uri        = optional(string, null)
    deletion_protection = optional(bool, false)
  }))
  nullable = false
  default  = {}
}

variable "secops_group_principals" {
  description = "Cloud Identity group emails assigned to predefined SecOps admin, editor, viewer, and SOAR admin roles."
  type = object({
    admins      = optional(list(string), [])
    editors     = optional(list(string), [])
    viewers     = optional(list(string), [])
    soar_admins = optional(list(string), [])
  })
  nullable = false
  default  = {}
}

variable "secops_instance_config" {
  description = "Google SecOps tenant configuration (customer_id and region obtained after Step 2 onboarding)."
  type = object({
    customer_id = string
    region      = string
  })
}

variable "secops_soar_networks" {
  description = "Map of SecOps SOAR internal CIDR network ranges used to classify internal and external entities."
  type = map(object({
    display_name = string
    address      = string
    environments = optional(list(string), ["Default Environment"])
    priority     = optional(number, 100)
  }))
  nullable = false
  default  = {}
}

variable "secops_watchlists" {
  description = "Optional map of Google SecOps manual entity watchlists with risk score multipliers."
  type = map(object({
    display_name       = string
    watchlist_id       = optional(string)
    description        = optional(string)
    multiplying_factor = optional(number, 1.0)
    pinned             = optional(bool, false)
  }))
  nullable = false
  default  = {}
}

variable "secrets_config" {
  description = "Optional per-stage Secret Manager settings (such as optional CMEK encryption key for Stage 1 secrets)."
  type = object({
    kms_key_id = optional(string)
  })
  nullable = false
  default  = {}
}

variable "soar_baseline_config" {
  description = "Opt-in starter SOAR taxonomy (case stages, close definitions, case tags, and RFC 1918 internal networks) merged with explicit user maps."
  type = object({
    enabled                        = optional(bool, false)
    include_case_stages            = optional(bool, true)
    include_case_close_definitions = optional(bool, true)
    include_case_tags              = optional(bool, true)
    include_rfc1918_networks       = optional(bool, true)
    default_environments           = optional(list(string), ["Default Environment"])
  })
  nullable = false
  default  = {}
}

variable "third_party_integration_config" {
  description = "SecOps Feeds configuration for Microsoft Entra ID (Azure AD), Okta, and Google Workspace logs and context ingestion. Prefer secret_manager_config over inline credentials."
  type = object({
    azure_ad = optional(object({
      secret_manager_config = optional(object({
        region      = string
        secret_name = string
        version     = optional(string)
      }))
      oauth_credentials = object({
        client_id     = string
        client_secret = optional(string)
      })
      retrieve_devices = optional(bool, true)
      retrieve_groups  = optional(bool, true)
      tenant_id        = string
    }))
    okta = optional(object({
      api_key                    = optional(string)
      hostname                   = string
      manager_id_reference_field = string
      secret_manager_config = optional(object({
        region      = string
        secret_name = string
        version     = optional(string)
      }))
    }))
    workspace = optional(object({
      customer_id    = string
      delegated_user = string
      applications = optional(list(string), [
        "access_transparency", "admin", "calendar", "chat", "drive", "gcp",
        "gplus", "groups", "groups_enterprise", "jamboard", "login", "meet",
        "mobile", "rules", "saml", "token", "user_accounts",
        "context_aware_access", "chrome", "data_studio", "keep",
      ])
    }))
  })
  nullable = false
  default  = {}

  validation {
    condition = (
      var.third_party_integration_config.azure_ad == null ||
      var.third_party_integration_config.azure_ad.secret_manager_config != null ||
      var.third_party_integration_config.azure_ad.oauth_credentials.client_secret != null
    )
    error_message = "For third_party_integration_config.azure_ad, provide either secret_manager_config or oauth_credentials.client_secret."
  }

  validation {
    condition = (
      var.third_party_integration_config.okta == null ||
      var.third_party_integration_config.okta.secret_manager_config != null ||
      var.third_party_integration_config.okta.api_key != null
    )
    error_message = "For third_party_integration_config.okta, provide either secret_manager_config or api_key."
  }
}

variable "webhook_feeds_config" {
  description = "SecOps HTTPS push webhook feeds configuration."
  type = map(object({
    display_name    = optional(string)
    log_type        = string
    split_delimiter = optional(string)
  }))
  default  = {}
  nullable = false
}
