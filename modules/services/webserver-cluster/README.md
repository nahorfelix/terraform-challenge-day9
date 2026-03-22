# Webserver Cluster Module

A production-ready Terraform module that creates a highly available, auto-scaling web application cluster on AWS. This module addresses the three most common Terraform module gotchas and implements professional infrastructure patterns.

## 🚨 Module Gotchas Addressed

This module specifically fixes the three most dangerous Terraform module gotchas:

### 1. File Path Resolution ✅ FIXED
Uses `path.module` for all file references to ensure paths are resolved correctly regardless of where the module is called from.

### 2. Inline Blocks vs Separate Resources ✅ FIXED  
Uses separate `aws_security_group_rule` resources instead of inline blocks, allowing callers to add additional rules without conflicts.

### 3. Module Output Dependencies ✅ FIXED
Provides granular outputs for specific resources rather than complex objects, preventing unnecessary module-wide dependencies.

## 🏗️ What This Module Creates

- **Application Load Balancer** - Distributes incoming HTTP traffic
- **Auto Scaling Group** - Manages EC2 instance capacity
- **Launch Template** - Defines instance configuration
- **Security Groups** - Network security with separate rules
- **Target Group** - Health checks and traffic routing
- **CloudWatch Alarms** - CPU-based scaling triggers (optional)
- **Auto Scaling Policies** - Scale up/down based on CPU utilization (optional)

## 📋 Usage

### Basic Example
```hcl
module "webserver_cluster" {
  source = "./modules/services/webserver-cluster"

  cluster_name = "my-web-app"
  min_size     = 2
  max_size     = 6
}

output "application_url" {
  value = "http://${module.webserver_cluster.alb_dns_name}"
}
```

### Advanced Example with Custom Configuration
```hcl
module "webserver_cluster" {
  source = "./modules/services/webserver-cluster"

  cluster_name       = "production-web"
  instance_type      = "t3.medium"
  min_size           = 3
  max_size           = 15
  server_port        = 8080
  enable_autoscaling = true

  custom_tags = {
    Environment = "production"
    Team        = "platform"
    Project     = "web-application"
    CostCenter  = "engineering"
  }
}
```

## 📥 Input Variables

### Required Variables

| Name | Description | Type | Example |
|------|-------------|------|---------|
| `cluster_name` | Unique identifier for all cluster resources | `string` | `"my-web-app"` |
| `min_size` | Minimum number of EC2 instances in the ASG | `number` | `2` |
| `max_size` | Maximum number of EC2 instances in the ASG | `number` | `10` |

### Optional Variables

| Name | Description | Type | Default | Notes |
|------|-------------|------|---------|-------|
| `instance_type` | EC2 instance type for the cluster | `string` | `"t3.micro"` | Choose based on performance needs |
| `server_port` | Port the server uses for HTTP | `number` | `8080` | Must match application configuration |
| `enable_autoscaling` | Whether to enable auto scaling policies | `bool` | `true` | Creates CloudWatch alarms and scaling policies |
| `custom_tags` | Custom tags to apply to all resources | `map(string)` | `{}` | Useful for cost allocation and organization |

## 📤 Outputs

### Core Infrastructure Outputs

| Name | Description | Use Case |
|------|-------------|----------|
| `alb_dns_name` | DNS name of the Application Load Balancer | Access the deployed application |
| `alb_arn` | ARN of the load balancer | Route 53 alias records, WAF integration |
| `alb_zone_id` | Hosted zone ID of the load balancer | Route 53 alias records |
| `asg_name` | Name of the Auto Scaling Group | CloudWatch alarms, notifications |
| `asg_arn` | ARN of the Auto Scaling Group | IAM policies, SNS notifications |

### Security Outputs

| Name | Description | Use Case |
|------|-------------|----------|
| `alb_security_group_id` | ID of the ALB security group | Add custom ingress rules |
| `instance_security_group_id` | ID of the instance security group | Database access rules |

### Scaling Outputs (when `enable_autoscaling = true`)

| Name | Description | Use Case |
|------|-------------|----------|
| `autoscaling_enabled` | Whether autoscaling policies are enabled | Conditional resource creation |
| `scale_up_policy_arn` | ARN of the scale up policy | Custom CloudWatch alarms |
| `scale_down_policy_arn` | ARN of the scale down policy | Custom CloudWatch alarms |

## ⚙️ How Auto Scaling Works

When `enable_autoscaling = true`, the module creates:

### Scaling Policies
- **Scale Up**: Adds 1 instance when triggered
- **Scale Down**: Removes 1 instance when triggered
- **Cooldown**: 5-minute pause between scaling actions

### CloudWatch Alarms
- **High CPU Alarm**: Triggers when CPU > 80% for 4 minutes
- **Low CPU Alarm**: Triggers when CPU < 10% for 4 minutes
- **Evaluation**: Based on average CPU across all instances

### Health Monitoring
- **Target Group Health Checks**: HTTP GET to `/` every 30 seconds
- **Healthy Threshold**: 2 consecutive successful checks
- **Unhealthy Threshold**: 2 consecutive failed checks
- **Timeout**: 5 seconds per check

## 🔒 Security Model

### Network Security
- **Internet → ALB**: HTTP (port 80) from anywhere
- **ALB → Instances**: Application port from ALB security group only
- **Instances → Internet**: All outbound traffic allowed

### Access Control
- No SSH access configured by default
- Use AWS Systems Manager Session Manager for instance access
- Security groups use separate rules for maximum flexibility

### Resource Security
- Dynamic AMI selection ensures latest security patches
- All resources support custom tagging for organization
- Launch template uses latest version for zero-downtime updates

## 💰 Cost Breakdown

### EC2 Instances (us-east-1, monthly)
- **t3.micro**: ~$8.50 (Free Tier eligible for first 12 months)
- **t3.small**: ~$17.00
- **t3.medium**: ~$34.00
- **t3.large**: ~$67.00

### Load Balancer
- **Application Load Balancer**: ~$16.20/month base cost
- **Load Balancer Capacity Units**: $0.008 per LCU-hour

### CloudWatch (when autoscaling enabled)
- **Metric Alarms**: $0.10 per alarm per month (2 alarms = $0.20)
- **Custom Metrics**: $0.30 per metric per month (if using custom metrics)

### Data Transfer
- **Inbound**: Free
- **Outbound**: $0.09 per GB for first 10 TB

## 🛠️ Requirements

### AWS Resources
- Default VPC with public subnets
- Internet Gateway attached to VPC
- Sufficient EC2 instance limits for chosen instance type

### Terraform Requirements
```hcl
terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}
```

### AWS Permissions
The deploying user/role needs permissions for:
- EC2: instances, launch templates, security groups, AMI describe
- Auto Scaling: groups, policies, describe actions
- Elastic Load Balancing: load balancers, target groups, listeners
- CloudWatch: alarms, metrics (if autoscaling enabled)
- VPC: describe VPCs, subnets

## 🚨 Known Limitations

1. **Default VPC Dependency**: Module uses the default VPC and its subnets
2. **Region Specific**: Hardcoded availability zones for us-east-1
3. **HTTP Only**: No HTTPS/SSL support (add ALB listeners for SSL termination)
4. **Single Application**: Designed for one application per module instance
5. **No Custom AMI**: Uses latest Amazon Linux 2 AMI only

---

*This module was developed as part of the 30-Day Terraform Challenge Day 9, focusing on advanced module patterns and gotcha prevention.*