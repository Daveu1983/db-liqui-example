resource "google_project_service" "enabled" {
  for_each = var.api_services

  project            = var.project_id
  service            = each.value
  disable_on_destroy = false
}