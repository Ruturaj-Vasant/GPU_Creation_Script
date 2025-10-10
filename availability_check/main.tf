terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.50.0"
    }
  }

  required_version = ">= 1.5.0"
}

provider "google" {
  project = var.project
}

# --- 1️⃣ Get all available regions ---
data "google_compute_regions" "available" {}

# --- 2️⃣ Machine type to check ---
variable "machine_type" {
  description = "Machine type to check (e.g. e2-medium, n1-standard-4)"
  type        = string
  default     = "e2-medium"
}

# Project variable for provider
variable "project" {
  description = "GCP project ID"
  type        = string
}

# --- 3️⃣ Get zones per region ---
data "google_compute_zones" "zones" {
  for_each = toset(data.google_compute_regions.available.names)
  region   = each.value
}

locals {
  regions = data.google_compute_regions.available.names
  all_zones = flatten([for r in local.regions : data.google_compute_zones.zones[r].names])
  # Limit the table to a manageable number of zones (at least 10)
  zones_table = slice(local.all_zones, 0, var.max_zones)
}

# --- 4️⃣ Query available machine types per zone ---
data "google_compute_machine_types" "available" {
  for_each = toset(local.all_zones)
  zone     = each.value
}

# --- 5️⃣ Find which zones have the desired machine type ---
locals {
  available_zones = [
    for z, mt in data.google_compute_machine_types.available :
    z if contains([for m in mt.machine_types : m.name], var.machine_type)
  ]
}

# --- 6️⃣ Output results ---
output "available_zones" {
  description = "Zones where the given machine type is available"
  value       = local.available_zones
}

output "regions_checked" {
  value = local.regions
}

# --- 7️⃣ GPU availability per zone for a selected accelerator type ---
variable "gpu_type" {
  description = "GPU accelerator type to check (e.g., nvidia-tesla-t4)"
  type        = string
  default     = "nvidia-tesla-t4"
}

data "google_compute_accelerator_types" "per_zone" {
  for_each = toset(local.all_zones)
  zone     = each.value
}

locals {
  gpu_available_zones = [
    for z, at in data.google_compute_accelerator_types.per_zone :
    z if contains([for a in at.accelerator_types : a.name], var.gpu_type)
  ]

  # Selected zone for creation: explicit var.zone, else first GPU-available zone
  selected_zone = coalesce(var.zone, try(element(local.gpu_available_zones, 0), null))

  # Table across first N zones, include availability and whether we plan to allocate
  zone_table = [
    for z in local.zones_table : {
      zone          = z,
      gpu_type      = var.gpu_type,
      gpu_available = contains(local.gpu_available_zones, z),
      gpu_allocated = var.enable_gpu && local.selected_zone != null && z == local.selected_zone
    }
  ]
}

output "gpu_available_zones" {
  description = "Zones where the given GPU type is listed"
  value       = local.gpu_available_zones
}

output "zone_table" {
  description = "Summary table across first max_zones"
  value       = local.zone_table
}

output "selected_zone" {
  description = "Zone chosen for GPU VM creation (if enabled)"
  value       = local.selected_zone
}
