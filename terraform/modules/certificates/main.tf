# Load balancer certificate. The PEM values arrive as variables; the example
# tfvars carries placeholders, and real key material must be supplied out of
# band (Terraform state will hold it either way - treat state as sensitive).

resource "oci_load_balancer_certificate" "this" {
  load_balancer_id   = var.load_balancer_id
  certificate_name   = var.certificate_name
  public_certificate = var.public_certificate_pem
  ca_certificate     = var.ca_certificate_pem
  private_key        = var.private_key_pem
}

output "test_surface" {
  value = {
    cert_name = var.certificate_name
    cert_lb   = oci_load_balancer_certificate.this.load_balancer_id
    lb_id     = var.load_balancer_id
  }
}
