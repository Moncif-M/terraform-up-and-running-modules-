#change check
terraform {
    required_providers {
        google = {
            source = "hashicorp/google"
            version = "~> 7.0"
        }
    }
}


locals {
  vm_startup_script = templatefile("${path.module}/startup_script.sh", {
    server_port = var.server_port
    db_address = data.terraform_remote_state.db.outputs.address
    db_port = data.terraform_remote_state.db.outputs.port
  })
}

resource "google_compute_network" "example" {
  name = "${var.cluster_name}vpc-example"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "example" {
  name = "${var.cluster_name}snet-example"
  ip_cidr_range = "10.0.1.0/24"
  region = var.region
  network = google_compute_network.example.id
}

resource "google_compute_subnetwork" "proxy_only" {
  name = "${var.cluster_name}snet-proxy-only"
  ip_cidr_range = "10.0.2.0/24"
  region = var.region
  network = google_compute_network.example.id
  purpose = "REGIONAL_MANAGED_PROXY"
  role = "ACTIVE"
}

resource "google_compute_firewall" "allow_http_8080" {
  name = "${var.cluster_name}fw-allow-http-${var.server_port}"
  network = google_compute_network.example.id
  direction = "INGRESS"
  source_ranges = ["0.0.0.0/0"]
  target_tags = ["web-server"]

  allow {
    protocol = "tcp"
    ports = [tostring(var.server_port)]
  }
}

resource "google_compute_firewall" "allow_ssh" {
  name = "${var.cluster_name}fw-allow-ssh"
  network = google_compute_network.example.id
  direction = "INGRESS"
  source_ranges = ["0.0.0.0/0"]
  target_tags = ["web-server"]

  allow {
    protocol = "tcp"
    ports = ["22"]
  }
}

resource "google_compute_instance_template" "example" {
  name_prefix = "${var.cluster_name}tpl-web-example-"
  machine_type = "e2-standard-2"
  region = var.region
  tags = ["web-server"]

  disk {
    source_image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
    auto_delete = true
    boot = true
    disk_type = "pd-standard"
  }

  network_interface {
    network = google_compute_network.example.id
    subnetwork = google_compute_subnetwork.example.id
    access_config { }
  }

  metadata = {
    ssh-keys = "ubuntu:${file("~/.ssh/id_ed25519.pub")}"
    startup-script = local.vm_startup_script
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "google_compute_region_instance_group_manager" "example" {
  name = "${var.cluster_name}mig-example"
  base_instance_name = "vm-example"
  region = var.region
  version {
    instance_template = google_compute_instance_template.example.id
  }
  named_port {
    name = "http-8080"
    port = var.server_port
  }

  update_policy {
    type = "PROACTIVE"
    minimal_action = "REPLACE"
    most_disruptive_allowed_action = "REPLACE"
    max_surge_fixed = 3
    max_unavailable_fixed = 0
  }
}

resource "google_compute_region_autoscaler" "example" {
  name = "${var.cluster_name}autoscaler-mig-example"
  region = var.region
  target = google_compute_region_instance_group_manager.example.id

  autoscaling_policy {
    min_replicas = 2
    max_replicas = 10
    cooldown_period = 60

    cpu_utilization {
      target = 0.6
    }
  }
}


resource "google_compute_health_check" "http" {
  name = "${var.cluster_name}hc-http-${var.server_port}"
  check_interval_sec = 15
  timeout_sec = 3
  healthy_threshold = 1
  unhealthy_threshold = 2

  http_health_check {
    port = var.server_port
    request_path = "/"
  }
}

resource "google_compute_global_address" "lb_ip" {
  name = "${var.cluster_name}lb-ip-${var.server_port}"
}

resource "google_compute_backend_service" "example" {
  name = "${var.cluster_name}be-service-example"
  protocol = "HTTP"
  port_name = "http-8080"
  timeout_sec = 20
  load_balancing_scheme = "EXTERNAL_MANAGED"
  health_checks = [google_compute_health_check.http.id]

  backend {
    group = google_compute_region_instance_group_manager.example.instance_group
    balancing_mode = "UTILIZATION"
    capacity_scaler = 1.0
  }
}

resource "google_compute_url_map" "example" {
  name = "${var.cluster_name}url-map-example"
  default_service = google_compute_backend_service.example.id
}

resource "google_compute_target_http_proxy" "example" {
  name = "${var.cluster_name}http-proxy-example"
  url_map = google_compute_url_map.example.id
}

resource "google_compute_global_forwarding_rule" "http_80" {
  name = "${var.cluster_name}fr-http-80"
  ip_protocol = "TCP"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  port_range = "80"
  target = google_compute_target_http_proxy.example.id
  ip_address = google_compute_global_address.lb_ip.id
}


data "terraform_remote_state" "db" {
  backend = "gcs"

  config = {
    bucket = var.db_remote_state_bucket
    prefix = var.db_remote_state_prefix
  }
}
