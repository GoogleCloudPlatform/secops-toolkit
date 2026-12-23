# Copyright 2026 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#      http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

project_id = "gcp-project-id"

monitoring_config = {
  deploy_dashboard          = true
  deploy_platform_dashboard = true
  default_auto_close        = "86400s"
  notification_channels_by_key = {
    soc_email = {
      display_name = "SOC Email"
      type         = "email"
      labels       = { email_address = "soc@example.com" }
    }
    oncall_pd = {
      display_name = "SOC PagerDuty"
      type         = "pagerduty"
      sensitive_labels = {
        service_key = "example-service-key"
      }
    }
    rules_slack = {
      display_name = "Detection Engineering Slack"
      type         = "slack"
      labels       = { channel_name = "#secops-rules" }
      sensitive_labels = {
        auth_token = "example-slack-token"
      }
    }
  }
  existing_notification_channels = [
    "projects/gcp-project-id/notificationChannels/1234567890",
  ]
  channel_routing = {
    by_domain = {
      rules = ["rules_slack"]
    }
    by_priority = {
      high = ["oncall_pd", "soc_email"]
    }
    by_severity = {
      critical = ["oncall_pd", "soc_email"]
      error    = ["soc_email"]
      warning  = ["soc_email"]
    }
    default = ["soc_email"]
  }
}

alerting_config = {
  secops_ingestion = {
    notifications_enabled = true
    quota_type            = "SHORT_TERM_DATA_RATE"
  }
  ingestion_quota_rejection = {
    notifications_enabled = true
    quota_types           = ["LONG_TERM_DAILY_LIMIT"]
  }
  secops_ingestion_quota = {
    notifications_enabled = true
    yearly_quota_tb       = 365
    quota_unit            = "TB"
  }
  ingestion_source_unhealthy = {
    enabled               = true
    notifications_enabled = true
    states                = ["FAILED"]
  }
  pipeline_high_latency = {
    enabled               = true
    notifications_enabled = true
  }
  pipeline_drop_rate = {
    enabled               = true
    notifications_enabled = true
  }
  forwarder_log_drops = {
    enabled               = true
    notifications_enabled = true
  }
  forwarder_heartbeat_stale = {
    enabled               = true
    notifications_enabled = true
  }
  forwarder_resource_high = {
    enabled               = true
    notifications_enabled = true
  }
  ha_cluster_silence = {
    fw_prod = {
      ingestion_sources     = ["fw-prod-1", "fw-prod-2"]
      notifications_enabled = true
    }
  }
  silent_hosts = {
    dc_core = {
      ingestion_sources     = ["dc-01", "dc-02"]
      notifications_enabled = true
    }
  }
  rule_execution_state = {
    notifications_enabled = true
    mode                  = "both"
    paused_channels       = ["oncall_pd", "rules_slack"]
  }
  rule_deleted_or_disabled = {
    notifications_enabled = true
    exempted_principals   = ["secops-dac@gcp-project-id.iam.gserviceaccount.com"]
  }
  feed_or_parser_deleted = {
    enabled               = true
    notifications_enabled = true
  }
  datarbac_scope_changed = {
    enabled               = true
    notifications_enabled = true
  }
  kms_key_disabled_or_destroyed = {
    enabled               = true
    notifications_enabled = true
  }
  vpc_sc_or_permission_denied = {
    enabled               = true
    notifications_enabled = true
  }
  feed_activity_errors = {
    enabled               = true
    notifications_enabled = true
  }
  soar_errors = {
    enabled               = true
    notifications_enabled = true
  }
  soar_etl_errors = {
    enabled               = true
    notifications_enabled = true
  }
}
