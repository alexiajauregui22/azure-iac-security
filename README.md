# Azure IaC Security

Terraform code for Azure resources, automatically scanned with **Checkov** in GitHub Actions on every push and pull request.

## Pipeline
`terraform fmt` → `terraform validate` → **Checkov scan** → results uploaded to GitHub Code Scanning (SARIF)

## Results
| Scan | Findings |
|---|---|
| Initial (insecure code) | 18 |
| After fixing critical issues | 8 |
| After hardening + documented risk acceptance | **0** |

## What was fixed
- **NSG:** removed RDP and SSH open to the internet; SSH only from an internal admin subnet
- **Key Vault:** purge protection, soft delete (90 days), public access disabled, firewall default deny
- **Storage:** TLS 1.2, HTTPS only, no public blobs, public access disabled, shared keys disabled (Entra ID only), soft delete, SAS expiration policy

## Accepted risks
Documented inline with `#checkov:skip` and a justification:
- LRS replication (demo, cost)
- Microsoft-managed keys (no critical data)
- Private endpoints (public access already disabled, planned improvement)
