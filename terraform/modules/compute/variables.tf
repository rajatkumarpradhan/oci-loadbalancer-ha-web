variable "compartment_ocid" {
  type        = string
  description = "Compartment that owns the pool and autoscaling configuration."
}

variable "name_prefix" {
  type        = string
  description = "Prefix for display names."
}

variable "image_ocid" {
  type        = string
  description = "OCID of the platform image for the instances."
}

variable "availability_domains" {
  type        = list(string)
  description = "Availability domains the pool spans (HA requires at least 2)."

  validation {
    condition     = length(var.availability_domains) >= 2
    error_message = "at least 2 availability domains are required for HA."
  }
}

variable "app_subnet_id" {
  type        = string
  description = "Private subnet for the instances."
}

variable "load_balancer_id" {
  type        = string
  description = "Load balancer OCID the pool registers with."
}

variable "backend_set_name" {
  type        = string
  description = "Backend set the pool registers with."
}

variable "app_port" {
  type        = number
  default     = 8080
  description = "Port the application listens on."
}

variable "min_instances" {
  type        = number
  default     = 2
  description = "Minimum pool size (HA floor)."

  validation {
    condition     = var.min_instances >= 2
    error_message = "HA requires at least 2 instances."
  }
}

variable "max_instances" {
  type        = number
  default     = 4
  description = "Maximum pool size under autoscaling."
}

variable "freeform_tags" {
  type        = map(string)
  default     = {}
  description = "Freeform tags applied to created resources."
}
