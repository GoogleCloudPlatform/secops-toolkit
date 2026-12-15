# SecOps pipelines

Sample GitOps repositories for managing Google Security Operations (Google SecOps) content through CI/CD pipelines.

| Pipeline | Scope and stack | Diagram |
| --- | --- | :---: |
| **[`dashboards-as-code`](./dashboards-as-code/)**<br>*Python, GitHub Actions* | Manages SecOps Native Dashboards as code | [<img src="./dashboards-as-code/images/diagram.png" alt="Dashboards as Code pipeline diagram" width="260">](./dashboards-as-code/) |
| **[`detection-as-code`](./detection-as-code/)**<br>*Terraform and Python, GitHub Actions and GitLab CI* | Manages YARA-L rules, rule tags, reference lists, and data tables | [<img src="./detection-as-code/images/diagram.png" alt="Detection as Code pipeline diagram" width="260">](./detection-as-code/) |
| **[`detection-as-code-multitenant`](./detection-as-code-multitenant/)**<br>*Python, GitLab CI* | Deploys detection rules and data tables across multiple tenants | [<img src="./detection-as-code-multitenant/images/diagram.png" alt="Multitenant Detection as Code pipeline diagram" width="260">](./detection-as-code-multitenant/) |
| **[`parsers-as-code`](./parsers-as-code/)**<br>*Python, GitHub Actions* | Manages CBN parsers and parser extensions with remote validation | [<img src="./parsers-as-code/images/diagram.png" alt="Parsers as Code pipeline diagram" width="260">](./parsers-as-code/) |
| **[`response-as-code`](./response-as-code/)**<br>*Python, GitHub Actions* | Manages SOAR playbooks through Chronicle REST APIs | [<img src="./response-as-code/images/diagram.png" alt="Response as Code pipeline diagram" width="260">](./response-as-code/) |
