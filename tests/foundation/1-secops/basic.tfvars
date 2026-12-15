# Copyright 2026 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     https://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

_tests     = true
project_id = "test-project"
secops_instance_config = {
  customer_id = "xxxxxxx-xxxxx-xxxxxx-xxxxxxx"
  region      = "europe"
}
secops_group_principals = {
  admins      = ["gcp-secops-admins@example.com"]
  editors     = ["gcp-secops-editors@example.com"]
  viewers     = ["gcp-secops-viewers@example.com"]
  soar_admins = ["gcp-secops-soar-admins@example.com"]
}
iam = {
  "group:secops-detection-engineers@example.com" = {
    roles = ["SecOpsDetectionEngineer", "SecOpsSOARViewer"]
  }
  "user:analyst@example.com" = {
    roles  = ["SecOpsScopedSOCAnalyst", "SecOpsSOARAnalyst"]
    scopes = ["gscope"]
  }
}
ingestion_api_config = {
  enabled = true
  service_accounts = {
    default = {
      name             = "secops-ingestion-api"
      display_name     = "SecOps Ingestion API"
      create_key       = true
      secret_accessors = ["group:gcp-secops-admins@example.com"]
    }
  }
}
automation_config = {
  enabled = true
  pipelines = {
    detection_as_code = {
      enabled          = true
      name             = "secops-dac"
      display_name     = "SecOps Detection-as-Code"
      roles            = ["SecOpsDetectionAsCode", "roles/chronicle.globalDataAccess"]
      wif_repositories = ["example-org/secops-detections"]
    }
    parsers_as_code = {
      enabled          = true
      name             = "secops-pac"
      display_name     = "SecOps Parsers-as-Code"
      roles            = ["SecOpsOnboardingEngineer"]
      wif_repositories = ["example-org/secops-parsers"]
    }
    response_as_code = {
      enabled          = true
      name             = "secops-rac"
      display_name     = "SecOps Response-as-Code"
      roles            = ["SecOpsResponseAsCode"]
      wif_repositories = ["example-org/secops-response"]
    }
  }
  wif_config = {
    enabled             = true
    pool_id             = "secops-cicd"
    provider_id         = "github"
    provider_template   = "github"
    attribute_condition = "assertion.repository_owner == 'example-org'"
  }
}
gcs_ingestion_bucket_config = {
  enabled            = true
  lifecycle_age_days = 14
  kms_key_id         = "projects/test-project/locations/europe-west1/keyRings/secops-keyring/cryptoKeys/secops-key"
  readers            = ["serviceAccount:chronicle-gcs-feed@test-project.iam.gserviceaccount.com"]
  writers            = ["serviceAccount:exporter@test-project.iam.gserviceaccount.com"]
}
factories_config = {
  rules            = "./data/secops_rules.yaml"
  rules_defs       = "./data/rules"
  data_tables      = "./data/secops_data_tables.yaml"
  data_tables_defs = "./data/data_tables"
}
third_party_integration_config = {
  azure_ad = {
    oauth_credentials = {
      client_id     = "xxxxxxx-xxxxx-xxxxx-xxxxxxx"
      client_secret = "xxxxxxxxxxxxxxxxxxxxxxxxx"
    }
    retrieve_devices = true
    retrieve_groups  = true
    tenant_id        = "xxxxxx-xxxxx-xxxxx-xxxxxxx"
  }
  workspace = {
    delegated_user = "secops-feed@example.com"
    customer_id    = "CXXXXXXXX"
  }
  okta = {
    api_key                    = "XXXXXXXXXXXXX"
    hostname                   = "xxxxx.okta.com"
    manager_id_reference_field = "managerId"
  }
}
monitoring_config = {
  enabled             = true
  notification_emails = ["user@example.com"]
}
secops_data_rbac_config = {
  labels = {
    corp = {
      description = "Corporate logs"
      label_id    = "corp"
      udm_query   = "principal.hostname=\"corp.example.com\""
    }
  }
  scopes = {
    corp = {
      description = "Corporate logs scope"
      scope_id    = "gscope"
      allowed_data_access_labels = [{
        data_access_label = "corp"
      }]
      denied_data_access_labels = [{
        ingestion_label = {
          ingestion_label_key   = "env"
          ingestion_label_value = "restricted"
        }
      }]
    }
  }
}
webhook_feeds_config = {
  okta = {
    log_type     = "OKTA"
    display_name = "webhook-okta"
  }
}
soar_baseline_config = {
  enabled              = true
  default_environments = ["Default Environment"]
}
secops_envs = {
  prod = {
    display_name       = "Production"
    description        = "Primary production environment"
    contact            = "SOC Lead"
    contact_email      = "soc@example.com"
    contact_phone      = "+390200000000"
    retention_duration = 12
    aliases            = ["prod-eu"]
  }
}
secops_case_stages = {
  triage = {
    display_name = "Triage"
    order        = 1
  }
}
secops_case_close_definitions = {
  phishing = {
    close_reason = "MALICIOUS"
    root_cause   = "Confirmed Phishing"
  }
}
secops_case_tags = {
  custom_tag = {
    display_name    = "Tier1-Alert"
    comparison_type = "EXACT"
    match_criteria  = "BY_VENDOR"
    priority        = 90
    value           = "Google"
  }
}
secops_soar_networks = {
  corp_vpc = {
    display_name = "Corp-VPC"
    address      = "10.200.0.0/16"
    environments = ["Default Environment"]
    priority     = 50
  }
}
secops_custom_logtypes = {
  INTERNAL_APP_CUSTOM = {
    log_type_label = "INTERNAL_APP_CUSTOM"
    display_name   = "Internal Application Logs"
    product_source = "Internal App Custom"
  }
}
secops_watchlists = {
  vip_users = {
    display_name       = "VIP Executives"
    description        = "High-value accounts with elevated risk score multiplier"
    multiplying_factor = 1.5
    pinned             = true
  }
}
secops_custom_lists = {
  approved_scanner = {
    category          = "Approved Scanners"
    entity_identifier = "203.0.113.10"
    environments      = ["Default Environment"]
  }
}
secops_bigquery_export = {
  enabled                  = true
  big_query_export_package = "BIG_QUERY_EXPORT_PACKAGE_ADVANCED"
  udm_events_settings = {
    enabled        = true
    retention_days = 90
  }
  rule_detections_settings = {
    enabled        = true
    retention_days = 365
  }
}
