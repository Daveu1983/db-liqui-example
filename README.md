# Private Cloud SQL Example

Terraform configuration for a small Google Cloud network and a private PostgreSQL Cloud SQL instance. It reserves subnet ranges for a future GKE cluster.

## What it creates

- A custom-mode VPC network.
- A subnet in the configured region with private Google access.
- Secondary subnet ranges for future GKE pods and services.
- A Private Service Access range and Service Networking connection for Cloud SQL private IP.
- A PostgreSQL 16 Cloud SQL instance and an `app` database. Public IPv4 is disabled.
- Required Compute Engine, Service Networking, and Cloud SQL APIs. Terraform leaves these APIs enabled when the infrastructure is destroyed.

The VPC is global; its subnet and Cloud SQL instance use the configured region. Region and optional zone values belong in the ignored local `terraform.tfvars`, not in committed Terraform code. If no zone is supplied, Google Cloud chooses the Cloud SQL zone within the selected region.

| Purpose | CIDR | Notes |
| --- | --- | --- |
| Subnet / nodes | `10.10.0.0/24` | Primary subnet range. |
| GKE pods | `10.20.0.0/22` | Future cluster secondary range; with the default GKE pod allocation, roughly four `/24` node blocks. |
| GKE services | `10.30.0.0/24` | Future cluster secondary range. |
| Cloud SQL Private Service Access | `/24` reserved range | Google-managed private service connectivity; not a subnet range for GKE. |

These ranges reserve address space; they do not create or cap a GKE cluster, node pool, pod count, or service count. Configure GKE's max pods per node and node pool size when adding the cluster, and resize ranges if needed.

## Requirements

- Terraform `>= 1.5`.
- A Google Cloud project with billing enabled and permissions to enable APIs and manage VPC networking and Cloud SQL.
- Google Cloud Application Default Credentials for the Terraform Google provider.

Authenticate with ADC, then prepare the local variables file:

```sh
gcloud auth application-default login
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
```

Edit `terraform/terraform.tfvars` with your project ID, region, and a unique Cloud SQL instance name. Optionally set `zone` to a zone within that region to choose the Cloud SQL instance's preferred location; leave it `null` to let Google Cloud choose.

## Run Terraform

From the repository root:

```sh
terraform -chdir=terraform init
terraform -chdir=terraform plan
terraform -chdir=terraform apply
```

Review the plan before applying. Cloud SQL and networking resources can incur charges. The connection name is available as the `postgres_connection_name` output:

```sh
terraform -chdir=terraform output postgres_connection_name
```

## Destroy

From the repository root:

```sh
terraform -chdir=terraform destroy
```

Terraform's dependencies order Cloud SQL before the Private Service Access connection during destroy. If Google Cloud reports that producer services are still using the connection, verify that Cloud SQL and any other consumers of the VPC have finished deleting, then retry. Do not remove the connection or its reserved range while a producer still depends on it.

## Security and production notes

This is a minimal example, not a production-ready database configuration. Cloud SQL backups are disabled, deletion protection is disabled, and the instance is zonal with a small `db-f1-micro` tier. Review availability, backup, deletion protection, sizing, and access requirements before using it for important data.

The local `terraform/terraform.tfvars` and Terraform state files may contain sensitive project or infrastructure data. They are ignored by Git; do not force-add them or commit credentials. Keep the example variables file populated only with placeholders.
