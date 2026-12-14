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

# tfdoc:file:description Optional native Chronicle watchlists, SOAR custom lists, and BigQuery export configuration.

resource "google_chronicle_watchlist" "default" {
  for_each = var.secops_watchlists

  project            = module.project.project_id
  location           = var.secops_instance_config.region
  instance           = var.secops_instance_config.customer_id
  watchlist_id       = coalesce(each.value.watchlist_id, each.key)
  display_name       = each.value.display_name
  description        = each.value.description
  multiplying_factor = each.value.multiplying_factor

  entity_population_mechanism {
    manual {}
  }

  watchlist_user_preferences {
    pinned = each.value.pinned
  }
}

resource "google_chronicle_custom_list" "default" {
  for_each = var.secops_custom_lists

  project           = module.project.project_id
  location          = var.secops_instance_config.region
  instance          = var.secops_instance_config.customer_id
  category          = each.value.category
  entity_identifier = each.value.entity_identifier
  environments      = jsonencode(each.value.environments)
}

resource "google_chronicle_big_query_export" "default" {
  count = var.secops_bigquery_export != null && var.secops_bigquery_export.enabled ? 1 : 0

  project                  = module.project.project_id
  location                 = var.secops_instance_config.region
  instance                 = var.secops_instance_config.customer_id
  big_query_export_package = var.secops_bigquery_export.big_query_export_package

  dynamic "entity_graph_settings" {
    for_each = var.secops_bigquery_export.entity_graph_settings == null ? [] : [var.secops_bigquery_export.entity_graph_settings]
    content {
      enabled        = entity_graph_settings.value.enabled
      retention_days = entity_graph_settings.value.retention_days
    }
  }

  dynamic "ioc_matches_settings" {
    for_each = var.secops_bigquery_export.ioc_matches_settings == null ? [] : [var.secops_bigquery_export.ioc_matches_settings]
    content {
      enabled        = ioc_matches_settings.value.enabled
      retention_days = ioc_matches_settings.value.retention_days
    }
  }

  dynamic "rule_detections_settings" {
    for_each = var.secops_bigquery_export.rule_detections_settings == null ? [] : [var.secops_bigquery_export.rule_detections_settings]
    content {
      enabled        = rule_detections_settings.value.enabled
      retention_days = rule_detections_settings.value.retention_days
    }
  }

  dynamic "udm_events_aggregates_settings" {
    for_each = var.secops_bigquery_export.udm_events_aggregates_settings == null ? [] : [var.secops_bigquery_export.udm_events_aggregates_settings]
    content {
      enabled        = udm_events_aggregates_settings.value.enabled
      retention_days = udm_events_aggregates_settings.value.retention_days
    }
  }

  dynamic "udm_events_settings" {
    for_each = var.secops_bigquery_export.udm_events_settings == null ? [] : [var.secops_bigquery_export.udm_events_settings]
    content {
      enabled        = udm_events_settings.value.enabled
      retention_days = udm_events_settings.value.retention_days
    }
  }
}
