output "address" {
  value       = google_sql_database_instance.example.ip_address.0.ip_address
  description = "Connect to the database at this endpoint"
}

output "port" {
  value       = 5432
  description = "The port the database is listening on"
}
