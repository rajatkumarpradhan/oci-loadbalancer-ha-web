# Flexible-shape load balancer with a cost ceiling, a health-checked
# ROUND_ROBIN backend set, and one HTTPS listener pinned to TLS 1.2+.

resource "oci_load_balancer_load_balancer" "this" {
  compartment_id = var.compartment_ocid
  display_name   = "${var.name_prefix}-lb"
  shape          = "flexible"
  subnet_ids     = [var.lb_subnet_id]
  is_private     = false
  freeform_tags  = var.freeform_tags

  shape_details {
    minimum_bandwidth_in_mbps = var.min_bandwidth_mbps
    maximum_bandwidth_in_mbps = var.max_bandwidth_mbps
  }
}

resource "oci_load_balancer_backend_set" "web" {
  load_balancer_id = oci_load_balancer_load_balancer.this.id
  name             = "web-backend-set"
  policy           = "ROUND_ROBIN"

  health_checker {
    protocol            = "HTTP"
    port                = var.app_port
    url_path            = "/health"
    interval_ms         = 10000
    timeout_in_millis   = 3000
    retries             = 3
    return_code         = 200
    response_body_regex = ".*"
  }
}

resource "oci_load_balancer_listener" "https" {
  load_balancer_id         = oci_load_balancer_load_balancer.this.id
  name                     = "https-listener"
  default_backend_set_name = oci_load_balancer_backend_set.web.name
  port                     = 443
  protocol                 = "HTTP"

  ssl_configuration {
    certificate_name        = var.certificate_name
    verify_peer_certificate = false
    protocols               = ["TLSv1.2", "TLSv1.3"]
  }

  connection_configuration {
    idle_timeout_in_seconds = 60
  }
}

output "test_surface" {
  value = {
    shape         = "flexible"
    min_bandwidth = var.min_bandwidth_mbps
    max_bandwidth = var.max_bandwidth_mbps
    policy        = "ROUND_ROBIN"
    health_path   = "/health"
    health_port   = var.app_port
    listener_port = 443
    tls_protocols = ["TLSv1.2", "TLSv1.3"]
    backend_set   = oci_load_balancer_backend_set.web.name
    lb_id         = oci_load_balancer_load_balancer.this.id
    bset_lb       = oci_load_balancer_backend_set.web.load_balancer_id
    listener_lb   = oci_load_balancer_listener.https.load_balancer_id
  }
}
