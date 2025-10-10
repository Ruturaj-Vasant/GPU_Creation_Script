resource "google_compute_instance" "gpu_vm" {
  count        = var.enable_gpu && local.selected_zone != null ? 1 : 0
  name         = "terraform-gpu-vm"
  zone         = local.selected_zone
  machine_type = "n1-standard-4"

  boot_disk {
    initialize_params {
      image = "debian-cloud/debian-12"
    }
  }

  # Attach GPU
  guest_accelerator {
    type  = var.gpu_type
    count = var.gpu_count
  }

  scheduling {
    on_host_maintenance = "TERMINATE"
    automatic_restart   = false
  }

  network_interface {
    network = "default"
    access_config {}
  }

  metadata = {
    ssh-keys = "ruturaj_vasant:${file("~/.ssh/id_rsa.pub")}"
  }

  tags = ["terraform-gpu-vm"]
}
