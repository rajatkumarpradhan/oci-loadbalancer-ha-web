# Offline architecture tests. The OCI provider is mocked: no credentials, no
# network, no cloud resources. Plan-phase runs assert literal module settings;
# the apply-phase run asserts cross-resource wiring.

mock_provider "oci" {}

variables {
  region                 = "ap-mumbai-1"
  tenancy_ocid           = "ocid1.tenancy.oc1..tftest"
  compartment_ocid       = "ocid1.compartment.oc1..tftest"
  alarm_email            = "alerts@example.com"
  image_ocid             = "ocid1.image.oc1..tftest"
  availability_domains   = ["AD-1", "AD-2"]
  public_certificate_pem = "placeholder-cert"
  ca_certificate_pem     = "placeholder-ca"
  private_key_pem        = "placeholder-key"
}

run "app_tier_is_private" {
  command = plan

  assert {
    condition     = module.network.test_surface.app_private && module.network.test_surface.app_port_vcn_only
    error_message = "app subnet must be private with the app port open only inside the VCN"
  }

  assert {
    condition     = module.network.test_surface.lb_https_only
    error_message = "public subnet must allow HTTPS ingress only"
  }

  assert {
    condition     = module.compute.test_surface.no_public_ip
    error_message = "instances must never get public IPs"
  }
}

run "pool_spans_multiple_ads" {
  command = plan

  assert {
    condition     = module.compute.test_surface.ad_count >= 2
    error_message = "pool must span at least 2 availability domains for HA"
  }

  assert {
    condition     = module.compute.test_surface.min_instances >= 2
    error_message = "pool must keep at least 2 instances (HA floor)"
  }

  assert {
    condition     = module.compute.test_surface.max_instances > module.compute.test_surface.min_instances
    error_message = "autoscaling ceiling must exceed the floor"
  }
}

run "free_tier_shape" {
  command = plan

  assert {
    condition     = module.compute.test_surface.shape == "VM.Standard.E2.1.Micro"
    error_message = "instances must use the free-tier micro shape"
  }
}

run "lb_is_flexible_with_health_checks" {
  command = plan

  assert {
    condition     = module.loadbalancer.test_surface.shape == "flexible"
    error_message = "load balancer must be flexible shape"
  }

  assert {
    condition     = module.loadbalancer.test_surface.policy == "ROUND_ROBIN"
    error_message = "backend set must be ROUND_ROBIN"
  }

  assert {
    condition     = module.loadbalancer.test_surface.health_path == "/health" && module.loadbalancer.test_surface.health_port == 8080
    error_message = "backend set must health-check the app port"
  }

  assert {
    condition     = module.loadbalancer.test_surface.min_bandwidth == 10 && module.loadbalancer.test_surface.max_bandwidth == 100
    error_message = "bandwidth floor/ceiling keep the shape cheap and capped"
  }
}

run "listener_is_tls12_plus" {
  command = plan

  assert {
    condition     = module.loadbalancer.test_surface.listener_port == 443
    error_message = "listener must serve 443"
  }

  assert {
    condition     = alltrue([for p in module.loadbalancer.test_surface.tls_protocols : contains(["TLSv1.2", "TLSv1.3"], p)])
    error_message = "TLS floor is 1.2; older protocols are not allowed"
  }
}

run "alarms_cover_backends_and_bandwidth" {
  command = plan

  assert {
    condition     = module.monitoring.test_surface.alarm_count == 2 && module.monitoring.test_surface.both_enabled
    error_message = "both LB alarms must be enabled"
  }

  assert {
    condition     = module.monitoring.test_surface.namespace == "oci_lbaas"
    error_message = "alarms must read the built-in oci_lbaas metric namespace"
  }

  assert {
    condition     = module.monitoring.test_surface.crit_severity == "CRITICAL" && module.monitoring.test_surface.warn_severity == "WARNING"
    error_message = "unhealthy-backends CRITICAL, bandwidth WARNING"
  }
}

run "wiring_apply" {
  command = apply

  assert {
    condition     = module.loadbalancer.test_surface.bset_lb == module.loadbalancer.test_surface.lb_id && module.loadbalancer.test_surface.listener_lb == module.loadbalancer.test_surface.lb_id
    error_message = "backend set and listener must attach to the module's LB"
  }

  assert {
    condition     = module.compute.test_surface.pool_lb == module.compute.test_surface.lb_id && module.compute.test_surface.pool_backendset == module.compute.test_surface.backend_set
    error_message = "pool must register with the module's LB and backend set"
  }

  assert {
    condition     = module.compute.test_surface.asg_pool == module.compute.test_surface.pool_id
    error_message = "autoscaling must target the module's instance pool"
  }

  assert {
    condition     = module.certificates.test_surface.cert_lb == module.certificates.test_surface.lb_id
    error_message = "certificate must attach to the module's LB"
  }

  assert {
    condition     = contains(module.monitoring.test_surface.destinations, module.monitoring.test_surface.topic_id)
    error_message = "alarms must deliver to the module's own topic"
  }
}
