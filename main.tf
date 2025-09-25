locals {
  gke_master_authorized_networks = [
    {
      cidr_block   = "0.0.0.0/0"
      display_name = "All networks"
    },
  ]
}

provider "google" {
  project = var.project_id
  region  = var.region
}

provider "kubernetes" {
  host                   = "https://
${module.gke.endpoint}"
  token                  = data.google_client_config.default.access_token
  cluster_ca_certificate = base64decode(module.gke.ca_certificate)
}

data "google_client_config" "default" {}

module "gke_vpc" {
  source       = "terraform-google-modules/network/google"
  version      = "~> 9.0"
  project_id   = var.project_id
  network_name = "${var.env_name}-vpc"
  subnets = [
    {
      subnet_name           = "${var.env_name}-gke-subnet"
      subnet_ip             = "10.10.0.0/20"
      subnet_region         = var.region
      subnet_private_access = "true"
      subnet_flow_logs      = "true"
      description           = "The subnet for the GKE cluster"
    }
  ]
  secondary_ranges = {
    "${var.env_name}-gke-subnet" = [
      {
        range_name    = "${var.env_name}-gke-pod-range"
        ip_cidr_range = "192.168.0.0/18"
      },
      {
        range_name    = "${var.env_name}-gke-svc-range"
        ip_cidr_range = "192.168.64.0/18"
      }
    ]
  }
}

module "gke" {
  source                 = "terraform-google-modules/kubernetes-engine/google"
  version                = "~> 31.0"
  project_id             = var.project_id
  name                   = "${var.env_name}-gke-cluster"
  region                 = var.region
  network                = module.gke_vpc.network_name
  subnetwork             = module.gke_vpc.subnets_names[0]
  ip_range_pods          = module.gke_vpc.secondary_ranges_name[0]
  ip_range_services      = module.gke_vpc.secondary_ranges_name[1]
  horizontal_pod_autoscaling = true
  enable_private_endpoint    = false
  enable_private_nodes       = true

  master_authorized_networks = local.gke_master_authorized_networks
  node_pools = [
    {
      name               = "default-node-pool"
      machine_type       = "e2-medium"
      node_locations     = "${var.region}-b,${var.region}-c"
      min_count          = 1
      max_count          = 3
      local_ssd_count    = 0
      spot               = false
      auto_repair        = true
      auto_upgrade       = true
      service_account    = "project-service-account@${var.project_id}.iam.gserviceaccount.com"
      preemptible        = false
      initial_node_count = 1
    },
  ]
}

resource "google_compute_managed_ssl_certificate" "default" {
  name    = "${var.env_name}-managed-cert"
  managed {
    domains = [var.domain_name]
  }
}

resource "google_compute_security_policy" "default" {
  name = "${var.env_name}-armor-policy"
  rule {
    action   = "deny(403)"
    priority = "2147483647"
    match {
      versioned_expr = "SRC_IPS_V1"
      config {
        src_ip_ranges = ["*"]
      }
    }
    description = "Default rule, deny all"
  }
}

resource "kubernetes_ingress_v1" "default" {
  metadata {
    name = "hello-world-ingress"
    annotations = {
      "kubernetes.io/ingress.global-static-ip-name" = "${var.env_name}-static-ip"
      "networking.gke.io/managed-certificates"      = google_compute_managed_ssl_certificate.default.name
      "networking.gke.io/security-policy"           = google_compute_security_policy.default.name
    }
  }
  spec {
    default_backend {
      service {
        name = kubernetes_service.hello_world.metadata[0].name
        port {
          number = 80
        }
      }
    }
  }
}

resource "google_compute_global_address" "default" {
  name = "${var.env_name}-static-ip"
}
resource "kubernetes_deployment" "hello_world" {
  metadata {
    name = "hello-world"
    labels = {
      app = "hello-world"
    }
  }

  spec {
    replicas = 2

    selector {
      match_labels = {
        app = "hello-world"
      }
    }

    template {
      metadata {
        labels = {
          app = "hello-world"
        }
      }

      spec {
        container {
          image = "gcr.io/google-samples/hello-app:1.0"
          name  = "hello-world"

          port {
            container_port = 8080
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "hello_world" {
  metadata {
    name = "hello-world-service"
  }
  spec {
    selector = {
      app = "hello-world"
    }
    port {
      port        = 80
      target_port = 8080
    }
    type = "NodePort"
  }
}
