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

# tfdoc:file:description VPC Service Controls configuration.

locals {
  vpc_sc_cmek_enabled = var.vpc_sc_config.cmek_enabled || var.cmek_config.enabled
  vpc_sc_soar_enabled = length(var.vpc_sc_config.soar_service_accounts) > 0

  paths = {
    for k, v in var.factories_config.paths : k => try(pathexpand(
      startswith(v, "/") || startswith(v, ".")
      ? v :
      "${var.factories_config.dataset}/${v}"
    ), null)
  }

  restricted_services = yamldecode(file(local.paths.restricted_services))

  # Discover all YAML access levels from the factory directory automatically.
  factory_access_levels = [
    for f in sort(try(fileset(local.paths.access_levels, "**/*.yaml"), [])) :
    "$access_levels:${trimsuffix(f, ".yaml")}"
  ]

  # Built-in conditional policies are attached only when enabled so no empty
  # identity lists are ever rendered into the Access Context Manager API.
  builtin_ingress_policy_names = ["cmek", "scc", "siem", "soar"]
  custom_ingress_policies = [
    for f in sort(try(fileset(local.paths.ingress_policies, "**/*.yaml"), [])) :
    "$ingress_policies:${trimsuffix(f, ".yaml")}"
    if !contains(local.builtin_ingress_policy_names, trimsuffix(f, ".yaml"))
  ]
  active_ingress_policies = concat(
    ["$ingress_policies:siem"],
    var.vpc_sc_config.scc_enabled ? ["$ingress_policies:scc"] : [],
    local.vpc_sc_cmek_enabled ? ["$ingress_policies:cmek"] : [],
    local.vpc_sc_soar_enabled ? ["$ingress_policies:soar"] : [],
    local.custom_ingress_policies,
  )

  builtin_egress_policy_names = ["secops"]
  custom_egress_policies = [
    for f in sort(try(fileset(local.paths.egress_policies, "**/*.yaml"), [])) :
    "$egress_policies:${trimsuffix(f, ".yaml")}"
    if !contains(local.builtin_egress_policy_names, trimsuffix(f, ".yaml"))
  ]
  active_egress_policies = concat(
    var.vpc_sc_config.scc_enabled ? ["$egress_policies:secops"] : [],
    local.custom_egress_policies,
  )

  perimeter_spec = {
    access_levels       = local.factory_access_levels
    resources           = ["$resource_sets:secops_project"]
    ingress_policies    = local.active_ingress_policies
    egress_policies     = local.active_egress_policies
    restricted_services = ["$service_sets:restricted_services"]
  }

  ctx = {
    resource_sets = {
      secops_project = ["projects/${module.project.number}"]
      secops_cmek_project = [
        "projects/${coalesce(var.vpc_sc_config.cmek_project_number, module.project.number)}"
      ]
    }
    identity_sets = {
      secops_ingress_identities = var.vpc_sc_config.scc_enabled ? [
        "serviceAccount:service-org-${var.organization_id}@gcp-sa-chronicle-soar.iam.gserviceaccount.com",
        "serviceAccount:service-org-${var.organization_id}@security-center-api.iam.gserviceaccount.com",
        "serviceAccount:service-org-${var.organization_id}@gcp-sa-csc-hpsa.iam.gserviceaccount.com",
        "serviceAccount:service-org-${var.organization_id}@gcp-sa-asm-hpsa.iam.gserviceaccount.com",
      ] : []
      secops_egress_identities = var.vpc_sc_config.scc_enabled ? [
        "serviceAccount:service-org-${var.organization_id}@gcp-sa-chronicle-soar.iam.gserviceaccount.com",
        "serviceAccount:service-org-${var.organization_id}@security-center-api.iam.gserviceaccount.com",
      ] : []
      secops_cmek_identities = local.vpc_sc_cmek_enabled ? [
        module.project.service_agents["chronicle"].iam_email,
      ] : []
      secops_soar_identities = var.vpc_sc_config.soar_service_accounts
    }
    service_sets = {
      restricted_services = local.restricted_services
    }
  }
}

module "vpc-sc" {
  for_each      = var.vpc_sc_config.enabled ? { secops = {} } : {}
  source        = "github.com/GoogleCloudPlatform/cloud-foundation-fabric//modules/vpc-sc?ref=v60.0.0"
  access_policy = var.access_policy
  access_policy_create = var.access_policy != null ? null : {
    parent = "organizations/${var.organization_id}"
    title  = var.vpc_sc_config.access_policy_title
    scopes = ["projects/${module.project.number}"]
  }
  context = local.ctx
  factories_config = {
    access_levels    = local.paths.access_levels
    egress_policies  = local.paths.egress_policies
    ingress_policies = local.paths.ingress_policies
    perimeters       = local.paths.perimeters
  }
  perimeters = {
    (var.vpc_sc_config.perimeter_name) = {
      use_explicit_dry_run_spec = !var.vpc_sc_config.enforce
      spec                      = var.vpc_sc_config.enforce ? null : local.perimeter_spec
      status                    = var.vpc_sc_config.enforce ? local.perimeter_spec : null
    }
  }
}
