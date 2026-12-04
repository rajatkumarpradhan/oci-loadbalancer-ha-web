variable "region" {
  type        = string
  description = "Home or working OCI region, e.g. ap-mumbai-1."
}

variable "tenancy_ocid" {
  type        = string
  description = "Tenancy OCID (dynamic groups are created at tenancy level)."
}

variable "compartment_ocid" {
  type        = string
  description = "Compartment that owns all resources."
}

variable "alarm_email" {
  type        = string
  description = "Email address that receives LB alerts."
}

variable "image_ocid" {
  type        = string
  description = "OCID of the platform image for the web instances."
}

variable "availability_domains" {
  type        = list(string)
  description = "Availability domain names the pool spans (at least 2)."
}

variable "public_certificate_pem" {
  type        = string
  description = "PEM-encoded server certificate (placeholder in the example)."
}

variable "ca_certificate_pem" {
  type        = string
  description = "PEM-encoded CA/chain certificate (placeholder in the example)."
}

variable "private_key_pem" {
  type        = string
  sensitive   = true
  description = "PEM-encoded private key (placeholder in the example; never commit a real key)."
}

variable "name_prefix" {
  type        = string
  default     = "haweb"
  description = "Prefix for display names."
}

variable "freeform_tags" {
  type = map(string)
  default = {
    project     = "oci-loadbalancer-ha-web"
    environment = "dev"
  }
  description = "Freeform tags applied to created resources."
}
