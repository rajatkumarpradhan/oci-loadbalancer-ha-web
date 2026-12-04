variable "compartment_ocid" {
  type        = string
  description = "Compartment that owns the load balancer."
}

variable "name_prefix" {
  type        = string
  description = "Prefix for display names."
}

variable "lb_subnet_id" {
  type        = string
  description = "Public subnet for the load balancer."
}

variable "certificate_name" {
  type        = string
  description = "Name of the certificate resource attached to this LB."
}

variable "app_port" {
  type        = number
  default     = 8080
  description = "Backend application port."
}

variable "min_bandwidth_mbps" {
  type        = number
  default     = 10
  description = "Minimum flexible-shape bandwidth in Mbps."

  validation {
    condition     = var.min_bandwidth_mbps >= 10 && var.min_bandwidth_mbps <= 8000
    error_message = "minimum bandwidth must be between 10 and 8000 Mbps."
  }
}

variable "max_bandwidth_mbps" {
  type        = number
  default     = 100
  description = "Maximum flexible-shape bandwidth in Mbps (cost ceiling)."
}

variable "freeform_tags" {
  type        = map(string)
  default     = {}
  description = "Freeform tags applied to created resources."
}
