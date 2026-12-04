output "topic_id" {
  value       = oci_ons_notification_topic.alerts.id
  description = "OCID of the alert notification topic."
}
