terraform {
  required_version = ">= 1.5"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 7.0"
    }
  }

}


resource "google_sql_database_instance" "example" {
  name             = "${var.env}_psql-tf-example-001"
  database_version = "POSTGRES_16"
  region           = "europe-west9"

  # Set to true only in lab/dev environments so terraform destroy succeeds
  deletion_protection = false

  settings {
    edition = "ENTERPRISE_PLUS"
    tier              = "db-perf-optimized-N-2" # 2 vCPU, 8 GiB RAM (closest to D2ds_v6)
    availability_type = "ZONAL"            # Single-zone (matches non-HA / no geo-redundancy)
    disk_type         = "PD_SSD"
    disk_size         = 32 # GiB (32768 MB)

    location_preference {
      zone = "europe-west9-b"
    }

    backup_configuration {
      enabled = true
      # Point-in-time recovery / backup retention is managed via backup_retention_settings
      backup_retention_settings {
        retained_backups = 7
        retention_unit   = "COUNT"
      }
    }
  }
}

resource "google_sql_user" "admin" {
  name     = var.db_admin_username
  instance = google_sql_database_instance.example.name
  password = var.db_admin_password
}

resource "google_sql_database" "example" {
  name      = "example_database"
  instance  = google_sql_database_instance.example.name
  charset   = "UTF8"
  collation = "en_US.UTF8"
}

