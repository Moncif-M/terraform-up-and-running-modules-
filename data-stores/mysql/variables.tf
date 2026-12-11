variable "db_admin_username" {
  type        = string
  description = "Administrator username for Azure MySQL Flexible Server"
  default     = "mysqladmin"
}

variable "db_admin_password" {
  type        = string
  description = "Administrator password for Azure MySQL Flexible Server"
  sensitive   = true
}


variable "env" {
  type = string
  description = "The Database instance environment"
}
