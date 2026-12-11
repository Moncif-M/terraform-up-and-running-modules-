output "lb_public_ip" {
    value = google_compute_global_address.lb_ip.address
    description = "GCP External HTTP Load Balancer IP address"
}
