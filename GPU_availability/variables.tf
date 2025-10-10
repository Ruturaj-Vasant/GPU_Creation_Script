variable "project_id"   { default = "csci-ga-3303" }
variable "machine_type" { default = "n1-standard-4" }
variable "gpu_type"     { default = "nvidia-tesla-t4" }
variable "gpu_count"    { default = 1 }
variable "zone"         { description = "Zone to deploy the GPU VM" }