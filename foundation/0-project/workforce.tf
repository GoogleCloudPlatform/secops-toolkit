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

# tfdoc:file:description Optional organization-level Workforce Identity Federation resources.

locals {
  workforce_pool_id = (
    var.workforce_identity_config.enabled
    ? (
      var.workforce_identity_config.create_pool
      ? google_iam_workforce_pool.secops[0].workforce_pool_id
      : var.workforce_identity_config.pool_id
    )
    : null
  )
}

resource "google_iam_workforce_pool" "secops" {
  count             = var.workforce_identity_config.enabled && var.workforce_identity_config.create_pool ? 1 : 0
  workforce_pool_id = var.workforce_identity_config.pool_id
  parent            = "organizations/${var.organization_id}"
  location          = "global"
  display_name      = var.workforce_identity_config.display_name
  description       = var.workforce_identity_config.description
  disabled          = var.workforce_identity_config.disabled
  session_duration  = var.workforce_identity_config.session_duration

  dynamic "access_restrictions" {
    for_each = var.workforce_identity_config.access_restrictions != null ? [var.workforce_identity_config.access_restrictions] : []
    content {
      disable_programmatic_signin = access_restrictions.value.disable_programmatic_signin
      dynamic "allowed_services" {
        for_each = access_restrictions.value.allowed_services
        content {
          domain = allowed_services.value
        }
      }
    }
  }
}

resource "google_iam_workforce_pool_provider" "providers" {
  for_each               = var.workforce_identity_config.enabled ? var.workforce_identity_config.providers : {}
  workforce_pool_id      = local.workforce_pool_id
  location               = "global"
  provider_id            = each.key
  display_name           = coalesce(each.value.display_name, each.key)
  description            = each.value.description
  disabled               = each.value.disabled
  detailed_audit_logging = each.value.detailed_audit_logging
  attribute_mapping      = each.value.attribute_mapping
  attribute_condition    = each.value.attribute_condition

  dynamic "saml" {
    for_each = each.value.saml != null ? [each.value.saml] : []
    content {
      idp_metadata_xml = (
        saml.value.idp_metadata_xml != null
        ? saml.value.idp_metadata_xml
        : file(saml.value.idp_metadata_xml_path)
      )
    }
  }

  dynamic "oidc" {
    for_each = each.value.oidc != null ? [each.value.oidc] : []
    content {
      issuer_uri = oidc.value.issuer_uri
      client_id  = oidc.value.client_id
      jwks_json  = oidc.value.jwks_json

      dynamic "client_secret" {
        for_each = try(var.workforce_identity_secrets[each.key].oidc_client_secret, null) != null ? [1] : []
        content {
          value {
            plain_text = var.workforce_identity_secrets[each.key].oidc_client_secret
          }
        }
      }

      dynamic "web_sso_config" {
        for_each = oidc.value.web_sso_config != null ? [oidc.value.web_sso_config] : []
        content {
          response_type             = web_sso_config.value.response_type
          assertion_claims_behavior = web_sso_config.value.assertion_claims_behavior
          additional_scopes         = web_sso_config.value.additional_scopes
        }
      }
    }
  }

  dynamic "extra_attributes_oauth2_client" {
    for_each = each.value.extra_attributes_oauth2_client != null ? [each.value.extra_attributes_oauth2_client] : []
    content {
      attributes_type = extra_attributes_oauth2_client.value.attributes_type
      issuer_uri      = extra_attributes_oauth2_client.value.issuer_uri
      client_id       = extra_attributes_oauth2_client.value.client_id

      client_secret {
        value {
          plain_text = var.workforce_identity_secrets[each.key].extra_attributes_client_secret
        }
      }

      dynamic "query_parameters" {
        for_each = extra_attributes_oauth2_client.value.filter != null ? [extra_attributes_oauth2_client.value.filter] : []
        content {
          filter = query_parameters.value
        }
      }
    }
  }
}
