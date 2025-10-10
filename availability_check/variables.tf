variable "zone" {
  description = "Zone for the VM (e.g., us-central1-a). If null, defaults to us-central1-a"
  type        = string
  default     = null
}

variable "enable_gpu" {
  description = "Whether to attach a GPU to the VM"
  type        = bool
  default     = false
}

variable "gpu_type" {
  description = "GPU accelerator type (e.g., nvidia-tesla-t4)"
  type        = string
  default     = "nvidia-tesla-t4"
}

variable "gpu_count" {
  description = "Number of GPUs to attach"
  type        = number
  default     = 1
}

variable "max_zones" {
  description = "How many zones to include in the summary table"
  type        = number
  default     = 12
}
