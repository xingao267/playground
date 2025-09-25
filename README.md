# Playground

This project contains Terraform configs to deploy a secure web application on GKE.

## Terraform Configurations

The Terraform configurations are located in the root directory of this project. They are organized as follows:

*   `main.tf`: This file contains the main Terraform configuration, which creates the VPC, subnet, GKE cluster, and Cloud NAT gateway.
*   `variables.tf`: This file contains the variables used in the Terraform configuration.
*   `outputs.tf`: This file contains the outputs of the Terraform configuration.

## How to Deploy

To deploy the Terraform configurations, you will need to have Terraform installed and configured with your Google Cloud credentials. Once you have done that, you can run the following commands:

```
terraform init
terraform plan
terraform apply
```

## Explanation of the Terraform Configs

The Terraform configs create the following resources:

*   **VPC:** A custom VPC is created to host the GKE cluster. This provides a secure and isolated environment for the cluster.
*   **Subnet:** A subnet is created for the GKE cluster. This allows you to control the IP address range of the cluster.
*   **GKE Cluster:** A private GKE cluster is created. This means that the cluster nodes do not have public IP addresses, which makes them more secure.
*   **Cloud NAT:** A Cloud NAT gateway is created to allow the GKE cluster to access the internet. This is necessary for the cluster to be able to pull container images from the Google Container Registry.
*   **Cloud Armor:** A Cloud Armor security policy is attached to the GKE cluster's ingress controller. This protects the web application from DDoS attacks and other web-based threats.