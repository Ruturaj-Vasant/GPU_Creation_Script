# GPU_Creation_Script

Finding a free GPU on Google Cloud is often the hard part. A T4 may be listed in a zone and still fail with "resource exhausted" when you try to create the VM. This repo automates the search: it lists the zones that offer the GPU type you want, then tries to provision a VM zone by zone with Terraform until one succeeds, and prints a summary table.

## What's here

| Folder | What it does |
|---|---|
| `GPU_availability/` | **Main tool.** `create_gpu_vm.sh` lists every zone, finds the zones that offer the requested GPU, and runs `terraform apply` zone by zone. It stops at the first success and prints the first `Error:` line for each zone that failed. It ends with a table of zone, whether the GPU is listed, and whether a VM was created. |
| `availability_check/` | **Terraform-only check.** It queries every region and zone through data sources. It outputs the zones where a machine type and a GPU type are available, plus a zone table, and can optionally create the VM in the first GPU zone it finds (`enable_gpu = true`). |
| `gpu/` | Minimal single-zone T4 VM, the starting point. |
| `cpu/` | Minimal CPU-only VM (`e2-medium`), for comparison and testing. |

## Usage

Prerequisites: `gcloud` (authenticated), `terraform` ≥ 1.5, and a GCP project with Compute Engine and GPU quota.

```bash
cd GPU_availability
# Optional overrides; these are the defaults
export GPU_TYPE=nvidia-tesla-t4 GPU_COUNT=1 MACHINE_TYPE=n1-standard-4 TEST_COUNT=10
./create_gpu_vm.sh
```

Set your project ID in `GPU_availability/variables.tf` (`project_id`) first.

Example summary (illustrative; zones vary by account and time):

```
Zone               | GPU available | GPU allocated to VM
---------------------------------------------------------------
asia-east1-a       | yes           | no
asia-east1-b       | no            | no
...
us-central1-b      | yes           | yes
```

To check availability with Terraform only:

```bash
cd availability_check
terraform init
terraform apply -var project=<your-project-id> -var gpu_type=nvidia-tesla-t4
# Add -var enable_gpu=true to create the VM in the first GPU zone found
```

## Clean up

The VM keeps running, and keeps billing, until you destroy it. The script prints the exact command at the end:

```bash
terraform destroy -auto-approve -var zone=<zone-it-created-in>
```

## Notes

- The script tries the first `TEST_COUNT` zones in alphabetical order and skips zones where the GPU isn't listed. Raise `TEST_COUNT` to search more widely.
- Terraform state and `*.tfvars` files are git-ignored. Never commit credentials.
