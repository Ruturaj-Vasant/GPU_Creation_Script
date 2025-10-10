resource "google_compute_instance" "cpu_vm" {
  count        = var.enable_gpu ? 0 : 1
  name         = "terraform-cpu-vm"
  machine_type = var.machine_type
  zone         = coalesce(var.zone, "us-central1-c")

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
      size  = 20
      type  = "pd-balanced"
    }
  }

  network_interface {
    network = "default"
    access_config {}
  }

  scheduling {
    on_host_maintenance = "MIGRATE"
    automatic_restart   = true
  }

  metadata = {
    enable-osconfig = "TRUE"
  }

  service_account {
    scopes = [
      "https://www.googleapis.com/auth/devstorage.read_only",
      "https://www.googleapis.com/auth/logging.write",
      "https://www.googleapis.com/auth/monitoring.write"
    ]
  }

  labels = {
    environment = "test"
    purpose     = "cpu-only-vm"
  }
}

output "cpu_vm_self_link" {
  value       = try(google_compute_instance.cpu_vm[0].self_link, null)
  description = "Self link of the created CPU VM (null if not created)"
}
