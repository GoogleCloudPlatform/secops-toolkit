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

# tfdoc:file:description SecOps Data RBAC, rules, reference lists, and data tables.

module "secops-data-rbac" {
  source = "../../modules/secops-data-rbac"
  secops_config = {
    customer_id = var.secops_instance_config.customer_id
    project     = module.project.project_id
    region      = var.secops_instance_config.region
  }
  labels = var.secops_data_rbac_config.labels
  scopes = var.secops_data_rbac_config.scopes
}

module "secops-rules" {
  count  = (var.factories_config.rules != null || var.factories_config.reference_lists != null) ? 1 : 0
  source = "../../modules/secops-rules"
  secops_config = {
    customer_id = var.secops_instance_config.customer_id
    project     = module.project.project_id
    region      = var.secops_instance_config.region
  }
  factories_config = {
    rules                = var.factories_config.rules
    rules_defs           = var.factories_config.rules_defs
    reference_lists      = var.factories_config.reference_lists
    reference_lists_defs = var.factories_config.reference_lists_defs
  }
  depends_on = [module.secops-data-rbac]
}

module "secops_data_tables" {
  count  = var.factories_config.data_tables != null ? 1 : 0
  source = "../../modules/secops-data-tables"
  secops_config = {
    customer_id = var.secops_instance_config.customer_id
    project     = module.project.project_id
    region      = var.secops_instance_config.region
  }
  factories_config = {
    data_tables      = var.factories_config.data_tables
    data_tables_defs = var.factories_config.data_tables_defs
  }
}
