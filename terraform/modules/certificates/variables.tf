variable "load_balancer_id" {
  type        = string
  description = "Load balancer OCID the certificate attaches to."
}

variable "certificate_name" {
  type        = string
  default     = "web-cert"
  description = "Name the listener uses to reference this certificate."

  validation {
    condition     = can(regex("^[a-zA-Z0-9-_]+$", var.certificate_name))
    error_message = "certificate name may only contain letters, digits, dash and underscore."
  }
}

variable "public_certificate_pem" {
  type        = string
  description = "PEM-encoded server certificate (placeholder in the example; rotate before real use)."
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
