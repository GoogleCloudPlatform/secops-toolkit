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

billing_project = "xxx-secops-toolkit-bootstrap"
project_id      = "xxx-prod-secops-2"
organization_id = "0231203213321"

project_create_config = {
  billing_account  = "xxxxxxxxxxxxxx"
  bootstrap_folder = true
}

workforce_identity_config = {
  enabled          = true
  pool_id          = "secops-workforce-pool"
  display_name     = "Google SecOps Workforce Pool"
  session_duration = "28800s"
  access_restrictions = {
    allowed_services            = ["chronicle.googleapis.com"]
    disable_programmatic_signin = false
  }
  providers = {
    entra-id-oidc = {
      display_name = "Entra ID OIDC"
      attribute_mapping = {
        "google.subject"       = "assertion.sub"
        "google.groups"        = "assertion.groups"
        "google.display_name"  = "assertion.name"
        "attribute.first_name" = "assertion.given_name"
        "attribute.last_name"  = "assertion.family_name"
        "attribute.user_email" = "assertion.email"
      }
      oidc = {
        issuer_uri = "https://login.microsoftonline.com/00000000-0000-0000-0000-000000000000/v2.0"
        client_id  = "example-client-id"
        web_sso_config = {
          response_type             = "CODE"
          assertion_claims_behavior = "MERGE_USER_INFO_OVER_ID_TOKEN_CLAIMS"
          additional_scopes         = ["email", "profile"]
        }
      }
      extra_attributes_oauth2_client = {
        attributes_type = "AZURE_AD_GROUPS_MAIL"
        issuer_uri      = "https://login.microsoftonline.com/00000000-0000-0000-0000-000000000000/v2.0"
        client_id       = "example-extra-attrs-client-id"
        filter          = "securityEnabled eq true"
      }
    }
    okta-saml = {
      display_name = "Okta SAML"
      attribute_mapping = {
        "google.subject"       = "assertion.subject"
        "google.groups"        = "assertion.attributes.groups"
        "google.display_name"  = "assertion.attributes.display_name[0]"
        "attribute.first_name" = "assertion.attributes.first_name[0]"
        "attribute.last_name"  = "assertion.attributes.last_name[0]"
        "attribute.user_email" = "assertion.attributes.emailaddress[0]"
      }
      saml = {
        idp_metadata_xml = "<EntityDescriptor entityID=\"https://example.okta.com/app/example\"/>"
      }
    }
  }
}

workforce_identity_secrets = {
  entra-id-oidc = {
    oidc_client_secret             = "example-placeholder-secret"
    extra_attributes_client_secret = "example-placeholder-extra-secret"
  }
}
