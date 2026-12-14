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

billing_project                    = "xxx-secops-toolkit-bootstrap"
project_id                         = "xxx-prod-secops-1"
organization_id                    = "0231203213321"
access_policy                      = 1234567890
allow_service_account_key_creation = true

project_create_config = {
  billing_account = "xxxxxxxxxxxxxx"
  parent          = "folders/9876543210"
}

vpc_sc_config = {
  enabled = true
  enforce = true
}
