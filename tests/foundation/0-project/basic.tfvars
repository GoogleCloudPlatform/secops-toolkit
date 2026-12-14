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

billing_project    = "xxx-secops-toolkit-bootstrap"
project_id         = "xxx-prod-secops-0"
organization_id    = "0231203213321"
essential_contacts = ["secops-alerts@example.com"]

project_create_config = {
  billing_account  = "xxxxxxxxxxxxxx"
  bootstrap_folder = true
}

onboarding_principals = [
  "group:secops-onboarding@example.com",
]

vpc_sc_config = {
  enabled     = true
  enforce     = false
  scc_enabled = true
  soar_service_accounts = [
    "serviceAccount:soar-sa@xxx-prod-secops-0.iam.gserviceaccount.com",
  ]
}

# CMEK configuration for SecOps
cmek_config = {
  enabled      = true
  location     = "europe-west1"
  keyring_name = "secops-keyring"
  key_name     = "secops-key"
}
