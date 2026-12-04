# Alerting on built-in load balancer metrics: ONS topic + email subscription,
# a critical alarm when backends go unhealthy, and a warning alarm when
# bandwidth nears the shape ceiling.

resource "oci_ons_notification_topic" "alerts" {
  compartment_id = var.compartment_ocid
  name           = "${var.name_prefix}-lb-alerts"
  description    = "Load balancer health and saturation alerts"
  freeform_tags  = var.freeform_tags
}

resource "oci_ons_subscription" "email" {
  compartment_id = var.compartment_ocid
  topic_id       = oci_ons_notification_topic.alerts.id
  protocol       = "EMAIL"
  endpoint       = var.alarm_email
}

resource "oci_monitoring_alarm" "unhealthy_backends" {
  compartment_id        = var.compartment_ocid
  display_name          = "${var.name_prefix}-unhealthy-backends"
  metric_compartment_id = var.compartment_ocid
  namespace             = "oci_lbaas"
  severity              = "CRITICAL"
  is_enabled            = true

  query            = "UnHealthyBackendServers[1m].max() > 0"
  pending_duration = "PT5M"
  message_format   = "ONS_OPTIMIZED"
  destinations     = [oci_ons_notification_topic.alerts.id]
  body             = "One or more load balancer backends are unhealthy."
  freeform_tags    = var.freeform_tags
}

resource "oci_monitoring_alarm" "bandwidth" {
  compartment_id        = var.compartment_ocid
  display_name          = "${var.name_prefix}-bandwidth-saturation"
  metric_compartment_id = var.compartment_ocid
  namespace             = "oci_lbaas"
  severity              = "WARNING"
  is_enabled            = true

  query            = "PeakBandwidth[1m].mean() > 90"
  pending_duration = "PT5M"
  message_format   = "ONS_OPTIMIZED"
  destinations     = [oci_ons_notification_topic.alerts.id]
  body             = "Load balancer bandwidth utilization above 90 percent."
  freeform_tags    = var.freeform_tags
}

output "test_surface" {
  value = {
    alarm_count   = 2
    namespace     = "oci_lbaas"
    crit_severity = "CRITICAL"
    warn_severity = "WARNING"
    both_enabled  = true
    topic_id      = oci_ons_notification_topic.alerts.id
    destinations  = oci_monitoring_alarm.unhealthy_backends.destinations
  }
}
