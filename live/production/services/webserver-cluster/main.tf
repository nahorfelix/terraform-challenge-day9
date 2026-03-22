terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

module "webserver_cluster" {
  source = "../../../../modules/services/webserver-cluster"

  cluster_name       = "webservers-production"
  instance_type      = "t3.small"
  min_size           = 2
  max_size           = 8
  server_port        = 8080
  enable_autoscaling = false  # Disable autoscaling in production for stability
  
  custom_tags = {
    Environment = "production"
    Project     = "terraform-challenge-day9"
    Team        = "platform"
    CriticalityLevel = "high"
  }
}

output "alb_dns_name" {
  value       = module.webserver_cluster.alb_dns_name
  description = "The domain name of the load balancer"
}