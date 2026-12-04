# oci-loadbalancer-ha-web

Highly available web tier on OCI: a flexible-shape **Load Balancer** with TLS termination and health-checked backends, an **instance pool** (free-tier micro shape) spread across availability domains with **autoscaling** on CPU, certificates managed as a load balancer resource, least-privilege **IAM**, and Monitoring/ONS alarms on unhealthy backends. Plus a dependency-free Python auditor that checks an LB configuration JSON against operability and TLS guardrails.

## Deployment status (read this first)

Nothing in this repo has been applied to a live OCI tenancy. What has actually run, in CI and locally:

- `terraform fmt`, `init -backend=false`, `validate` and `terraform test` (7 offline architecture tests against the OCI provider's mock mode, Terraform 1.17.2, no cloud credentials)
- Python unit tests (matrix 3.10-3.12) plus a demo run of the config auditor against a bundled simulated LB configuration, clearly labeled as simulated

What has NOT run: no `terraform apply`, no real load balancer, pool or instances created. The certificate PEM and private key in the tfvars example are **placeholders**, not real key material; the image OCID and availability domains are variables you must supply for a real apply. The sample config under `fn/` is **simulated**, hand-written to exercise the auditor.

## What it does

- **network**: VCN with an HTTPS-only public LB subnet and a private app subnet
- **compute**: instance configuration (VM.Standard.E2.1.Micro, no public IP), instance pool across availability domains attached to the LB backend set, autoscaling policy (2-4 instances on CPU)
- **loadbalancer**: flexible-shape LB (10-100 Mbps), ROUND_ROBIN backend set with HTTP health checks, HTTPS listener with TLS 1.2+
- **certificates**: load balancer certificate resource (PEM/key passed as variables; placeholders in the example)
- **iam**: dynamic group for the pool's instances + a minimal metrics policy
- **monitoring**: ONS topic + alarms on unhealthy backend servers and bandwidth saturation
- **auditor** (`fn/audit/lb_config_auditor.py`): grades an LB config JSON (health checker sanity, TLS floor, session persistence flags, bandwidth bounds) offline

## Layout

    terraform/
      modules/{network,compute,loadbalancer,certificates,iam,monitoring}
      environments/dev/  composition root + architecture.tftest.hcl (7 offline tests)
    fn/audit/            LB config auditor (Python, dependency-free)
    tests/               Python unit tests (auditor logic + Terraform hygiene)
    .github/workflows/   CI: Python matrix + terraform fmt/init/validate/test

## Local usage (no cloud needed)

    python -m unittest discover -s tests -v
    python fn/audit/lb_config_auditor.py < fn/sample_lb_config.json

Terraform (requires OCI credentials only for a real apply):

    cd terraform/environments/dev
    cp terraform.tfvars.example terraform.tfvars   # fill in your values
    terraform init && terraform plan
