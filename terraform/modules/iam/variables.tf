variable "compartment_ocid" {
  type        = string
  description = "Compartment where the policy is attached."
}

variable "tenancy_ocid" {
  type        = string
  description = "Tenancy OCID (dynamic groups live at tenancy level)."
}

variable "name_prefix" {
  type        = string
  description = "Prefix for display names."
}

variable "instance_pool_id" {
  type        = string
  description = "Instance pool OCID for the dynamic group rule."
}

variable "freeform_tags" {
  type        = map(string)
  default     = {}
  description = "Freeform tags applied to created resources."
}
