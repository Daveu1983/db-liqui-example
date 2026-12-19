variable "project_id" {
  description = "Google Cloud project ID"
  type        = string
}

variable "region" {
  description = "Google Cloud region for the network and Cloud SQL instance"
  type        = string
}

variable "zone" {
  description = "Optional preferred zone for the Cloud SQL instance"
  type        = string
  default     = null

  validation {
    condition     = var.zone == null || startswith(var.zone, "${var.region}-")
    error_message = "The preferred zone must belong to the selected region."
  }
}

variable "instance_name" {
  description = "Cloud SQL instance name"
  type        = string
}
