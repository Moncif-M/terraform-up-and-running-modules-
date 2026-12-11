variable "project_id" {
    description = "The GCP project ID where resources will be created"
    type = string
    default = "mouadgcpsandbox-856f"
}

variable "region" {
    description = "The GCP region for regional resources"
    type = string
    default = "europe-west4"
}

variable "server_port" {
    description = "The port that the server will use for the HTTP requests"
    type = number
    default = 8080
}

variable "db_remote_state_prefix" {
  description = "DB State Prefix"
  type = string
}

variable "db_remote_state_bucket" {
  description = "DB state bucket"
  type = string
}

variable "cluster_name" {
  description = "The name to use inside for all cluster resources"
  type = string
}
