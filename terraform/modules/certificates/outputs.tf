output "certificate_name" {
  value       = oci_load_balancer_certificate.this.certificate_name
  description = "Name of the certificate as referenced by listeners."
}
