# Google SecOps Monitoring Blueprint

Deploy Cloud Monitoring dashboards, notification channels, and operational alerting policies for Google Security Operations (Google SecOps).

This blueprint works both standalone and as a reusable child module (for example, it is invoked directly by [foundation/1-secops](../../foundation/1-secops/)).

<!-- BEGIN TOC -->
- [Resources provisioned](#resources-provisioned)
  - [1. Cloud Monitoring dashboard](#1-cloud-monitoring-dashboard)
  - [2. Alerting policies](#2-alerting-policies)
- [Deployment instructions](#deployment-instructions)
- [Files](#files)
- [Variables](#variables)
- [Outputs](#outputs)
<!-- END TOC -->

## Resources provisioned

### 1. Cloud Monitoring dashboard

When `monitoring_config.deploy_dashboard = true` (default), the blueprint creates the **SecOps API & Ingestion Health** dashboard covering:

- **Ingestion metrics**: Daily total ingested log count, ingested logs share by log type, events per second by log type, log count by forwarder ID, region, project ID, and daily ingestion volume in GiB.
- **Forwarder health**: Collector heartbeat table and stacked throughput breakdown by namespace, collector ID, and log type.
- **Chronicle API health**: Request rate (RPS), error rates (`4xx` vs `5xx`), `p95` and `p99` request latencies (seconds), and authentication failure spikes (`401`/`403`).

![SecOps Data Ingestion Health](images/data_ingestion.png)
![SecOps API Health](images/secops_apis.png)

### 2. Alerting policies

Each alert policy is individually configurable through `alerting_config` (`enabled`, `notifications_enabled`, and policy-specific thresholds or durations):

| Alert Policy | Category | Signal and Default Threshold | Severity |
|---|---|---|---|
| `secops_ingestion` | Ingestion | 10-minute ingestion byte rate > `80%` of burst quota | `warning` |
| `ingestion_quota_rejection` | Ingestion | Sustained rejected ingestion bytes (`> 0` for 5 minutes) | `critical` |
| `secops_ingestion_quota` | Ingestion | Rolling 24-hour ingestion volume > `yearly_quota_tb / 365` (default `1` TiB/year) | `warning` |
| `forwarder_buffer_usage` | Forwarders | Per-collector 1-hour mean forwarder buffer usage > `80%` (all input and buffer types by default) | `warning` |
| `secops_forwarder_silence` | Forwarders | No logs received from a `collector_id` for `3600s` | `warning` |
| `forwarder_log_type_silence` | Forwarders | No logs received for a `(collector_id, log_type)` pair for `3600s` | `warning` |
| `secops_normalized_events_drop` | Normalization | Normalized UDM events drop > `50%` below ingested raw logs over 1 hour (guarded by `min_raw_logs = 100` to suppress low-volume noise) | `warning` |
| `high_latency` | Chronicle API | `p95` request latency > `2s` for 5 minutes (`ALIGN_PERCENTILE_95`) | `warning` |
| `high_error_rate` | Chronicle API | Sustained `5xx` error rate > `0.1` req/s for 5 minutes | `warning` |
| `auth_failure` | Chronicle API | Sustained `401`/`403` rate > `5` req/s for 1 minute | `warning` |

> [!NOTE]
> By default, alert policies are created in disabled notification mode (`notifications_enabled = false`) for standalone deployments so you can tune thresholds before enabling paging. When invoked from `foundation/1-secops`, `monitoring_config.notifications_enabled` controls the default for all alerts.

## Deployment instructions

1. Navigate to the blueprint directory:

   ```shell
   cd blueprints/secops-monitoring
   ```

2. Copy and customize the sample variables file:

   ```shell
   cp terraform.tfvars.sample terraform.tfvars
   ```

3. Example `terraform.tfvars`:

   ```hcl
   project_id = "example-prod-secops-0"

   monitoring_config = {
     deploy_dashboard = true
     notification_channels = [
       {
         display_name = "SecOps Team Email"
         type         = "email"
         labels       = { email_address = "secops-team@example.com" }
         enabled      = true
       },
       {
         display_name = "PagerDuty Incident Alerts"
         type         = "pagerduty"
         labels       = { service_key = "example-pagerduty-service-key" }
         enabled      = true
       }
     ]
   }

   alerting_config = {
     secops_ingestion = {
       enabled               = true
       notifications_enabled = true
       threshold             = 80
     }
     secops_ingestion_quota = {
       enabled               = true
       notifications_enabled = true
       yearly_quota_tb       = 10
     }
     forwarder_buffer_usage = {
       enabled               = true
       notifications_enabled = true
       threshold             = 80
     }
     high_latency = {
       enabled               = true
       notifications_enabled = true
       threshold             = 2
     }
   }
   ```

4. Initialize, review the plan, and apply:

   ```shell
   terraform init
   terraform plan
   terraform apply
   ```

<!-- TFDOC OPTS files:1 show_extra:1 -->
<!-- BEGIN TFDOC -->
## Files

| name | description | resources |
|---|---|---|
| [alerting.tf](./alerting.tf) | Cloud Monitoring alert policies. | <code>google_monitoring_alert_policy</code> |
| [monitoring.tf](./monitoring.tf) | Cloud Monitoring dashboard. | <code>google_monitoring_dashboard</code> |
| [notification_channels.tf](./notification_channels.tf) | Cloud Monitoring notification channels. | <code>google_monitoring_notification_channel</code> |
| [outputs.tf](./outputs.tf) | Module outputs. |  |
| [variables.tf](./variables.tf) | Module variables. |  |
| [versions.tf](./versions.tf) | Version pins. |  |

## Variables

| name | description | type | required | default | producer |
|---|---|:---:|:---:|:---:|:---:|
| [project_id](variables.tf#L95) | The ID of the project where resources will be deployed. | <code>string</code> | ✓ |  |  |
| [alerting_config](variables.tf#L19) | Configuration for individual Cloud Monitoring alert policies. | <code title="object&#40;&#123;&#10;  secops_ingestion &#61; optional&#40;object&#40;&#123;&#10;    enabled               &#61; optional&#40;bool, true&#41;&#10;    notifications_enabled &#61; optional&#40;bool, false&#41;&#10;    threshold             &#61; optional&#40;number, 80&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;  ingestion_quota_rejection &#61; optional&#40;object&#40;&#123;&#10;    enabled               &#61; optional&#40;bool, true&#41;&#10;    notifications_enabled &#61; optional&#40;bool, false&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;  forwarder_buffer_usage &#61; optional&#40;object&#40;&#123;&#10;    enabled               &#61; optional&#40;bool, true&#41;&#10;    notifications_enabled &#61; optional&#40;bool, false&#41;&#10;    threshold             &#61; optional&#40;number, 80&#41;&#10;    input_types           &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;    buffer_types          &#61; optional&#40;list&#40;string&#41;, &#91;&#93;&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;  secops_forwarder_silence &#61; optional&#40;object&#40;&#123;&#10;    enabled               &#61; optional&#40;bool, true&#41;&#10;    notifications_enabled &#61; optional&#40;bool, false&#41;&#10;    duration              &#61; optional&#40;string, &#34;3600s&#34;&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;  forwarder_log_type_silence &#61; optional&#40;object&#40;&#123;&#10;    enabled               &#61; optional&#40;bool, true&#41;&#10;    notifications_enabled &#61; optional&#40;bool, false&#41;&#10;    duration              &#61; optional&#40;string, &#34;3600s&#34;&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;  secops_normalized_events_drop &#61; optional&#40;object&#40;&#123;&#10;    enabled               &#61; optional&#40;bool, true&#41;&#10;    notifications_enabled &#61; optional&#40;bool, false&#41;&#10;    threshold             &#61; optional&#40;number, 50&#41;&#10;    duration              &#61; optional&#40;string, &#34;3600s&#34;&#41;&#10;    min_raw_logs          &#61; optional&#40;number, 100&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;  high_latency &#61; optional&#40;object&#40;&#123;&#10;    enabled               &#61; optional&#40;bool, true&#41;&#10;    notifications_enabled &#61; optional&#40;bool, false&#41;&#10;    threshold             &#61; optional&#40;number, 2&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;  high_error_rate &#61; optional&#40;object&#40;&#123;&#10;    enabled               &#61; optional&#40;bool, true&#41;&#10;    notifications_enabled &#61; optional&#40;bool, false&#41;&#10;    threshold             &#61; optional&#40;number, 0.1&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;  auth_failure &#61; optional&#40;object&#40;&#123;&#10;    enabled               &#61; optional&#40;bool, true&#41;&#10;    notifications_enabled &#61; optional&#40;bool, false&#41;&#10;    threshold             &#61; optional&#40;number, 5&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;  secops_ingestion_quota &#61; optional&#40;object&#40;&#123;&#10;    enabled               &#61; optional&#40;bool, true&#41;&#10;    notifications_enabled &#61; optional&#40;bool, false&#41;&#10;    yearly_quota_tb       &#61; optional&#40;number, 1&#41;&#10;  &#125;&#41;, &#123;&#125;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |
| [monitoring_config](variables.tf#L80) | Configuration for monitoring dashboard and notification channels. | <code title="object&#40;&#123;&#10;  deploy_dashboard &#61; optional&#40;bool, true&#41;&#10;  notification_channels &#61; optional&#40;list&#40;object&#40;&#123;&#10;    display_name &#61; string&#10;    type         &#61; string&#10;    labels       &#61; map&#40;string&#41;&#10;    enabled      &#61; optional&#40;bool, true&#41;&#10;  &#125;&#41;&#41;, &#91;&#93;&#41;&#10;&#125;&#41;">object&#40;&#123;&#8230;&#125;&#41;</code> |  | <code>&#123;&#125;</code> |  |

## Outputs

| name | description | sensitive | consumers |
|---|---|:---:|---|
| [alert_policy_ids](outputs.tf#L17) | Map of created Cloud Monitoring alert policy resource names. |  |  |
| [dashboard_id](outputs.tf#L35) | Resource ID of the SecOps Cloud Monitoring dashboard, if deployed. |  |  |
| [notification_channel_names](outputs.tf#L40) | Map of created Cloud Monitoring notification channel resource names. |  |  |
<!-- END TFDOC -->
