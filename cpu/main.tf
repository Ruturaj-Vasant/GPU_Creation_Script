terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 6.0"
    }
  }
}

provider "google" {
  project = "csci-ga-3303"
  region  = "us-central1"
  zone    = "us-central1-c"
}

# -----------------------------
# CPU-only Virtual Machine
# -----------------------------
resource "google_compute_instance" "cpu_vm" {
  name         = "cpu-vm"
  machine_type = "e2-medium"        # 2 vCPUs, 4GB RAM
  zone         = "us-central1-c"

  # Boot disk (OS image)
  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 20
      type  = "pd-balanced"
    }
  }

  # Network config
  network_interface {
    network = "default"
    access_config {}  # assigns an external IP
  }

  # Scheduling & restart behavior
  scheduling {
    on_host_maintenance = "MIGRATE"   # allowed for CPU VMs
    automatic_restart   = true
  }

  # Metadata (enables OS config agent)
  metadata = {
    enable-osconfig = "TRUE"
  }

  # Default service account (logs, monitoring)
  service_account {
    scopes = [
      "https://www.googleapis.com/auth/devstorage.read_only",
      "https://www.googleapis.com/auth/logging.write",
      "https://www.googleapis.com/auth/monitoring.write"
    ]
  }

  # Optional labels
  labels = {
    environment = "test"
    purpose     = "cpu-only-vm"
  }
}