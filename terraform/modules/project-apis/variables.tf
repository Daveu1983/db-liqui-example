variable "project_id" {
  type = string
}

variable "api_services" {
  description = "Google APIs to enable for the project"
  type        = set(string)
}