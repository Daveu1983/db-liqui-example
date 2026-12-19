module "project_apis" {
  source = "./modules/project-apis"

  project_id = var.project_id
  api_services = [
    "compute.googleapis.com",
    "servicenetworking.googleapis.com",
    "sqladmin.googleapis.com",
  ]
}

resource "google_compute_network" "db" {
  name                    = "${var.instance_name}-network"
  auto_create_subnetworks = false
  routing_mode            = "REGIONAL"

  depends_on = [module.project_apis]
}

resource "google_compute_subnetwork" "db" {
  name                     = "${var.instance_name}-subnet"
  region                   = var.region
  network                  = google_compute_network.db.id
  ip_cidr_range            = "10.10.0.0/24"
  private_ip_google_access = true

  secondary_ip_range {
    range_name    = "pods"
    ip_cidr_range = "10.20.0.0/22"
  }

  secondary_ip_range {
    range_name    = "services"
    ip_cidr_range = "10.30.0.0/24"
  }
}

resource "google_compute_global_address" "private_service_range" {
  name          = "${var.instance_name}-private-services"
  address_type  = "INTERNAL"
  purpose       = "VPC_PEERING"
  prefix_length = 24
  network       = google_compute_network.db.id
}

resource "google_service_networking_connection" "private_vpc_connection" {
  network                 = google_compute_network.db.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_service_range.name]
}

resource "google_sql_database_instance" "postgres" {
  name                = var.instance_name
  database_version    = "POSTGRES_16"
  region              = var.region
  deletion_protection = false

  settings {
    edition           = "ENTERPRISE"
    tier              = "db-f1-micro"
    availability_type = "ZONAL"
    disk_type         = "PD_SSD"
    disk_size         = 10
    disk_autoresize   = true

    backup_configuration {
      enabled = false
    }

    dynamic "location_preference" {
      for_each = var.zone == null ? [] : [var.zone]

      content {
        zone = location_preference.value
      }
    }

    ip_configuration {
      ipv4_enabled    = false
      private_network = google_compute_network.db.id
    }
  }

  depends_on = [google_service_networking_connection.private_vpc_connection]
}

resource "google_sql_database" "app" {
  name     = "app"
  instance = google_sql_database_instance.postgres.name
}

output "postgres_connection_name" {
  value = google_sql_database_instance.postgres.connection_name
}
