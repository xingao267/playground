variable "project_id" {
  description = "The project ID to host the GKE cluster in"
  type        = string
}

variable "region" {
  description = "The region to host the GKE cluster in"
  type        = string
  default     = "us-central1"
}

variable "env_name" {
  description = "The environment name to use for the GKE cluster"
  type        = string
  default     = "dev"
}

variable "domain_name" {
  description = "The domain name to use for the web app"
  type        = string
}