variable "compartment_ocid" {
  type        = string
  description = "Compartment that owns the network."
}

variable "name_prefix" {
  type        = string
  description = "Prefix for display names."
}

variable "vcn_cidr" {
  type        = string
  default     = "10.50.0.0/16"
  description = "VCN CIDR block."
}

variable "lb_subnet_cidr" {
  type        = string
  default     = "10.50.1.0/24"
  description = "Public subnet for the load balancer."
}

variable "app_subnet_cidr" {
  type        = string
  default     = "10.50.2.0/24"
  description = "Private subnet for the application instances."
}

variable "freeform_tags" {
  type        = map(string)
  default     = {}
  description = "Freeform tags applied to created resources."
}
