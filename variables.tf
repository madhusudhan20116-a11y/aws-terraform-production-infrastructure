variable "region" {
  type = string
  default = "ap-south-1"
}
variable "name" {
  type = string
  default = "threadline-lab"
}
variable "environment" {
  type = string
  default = "dev"
  validation {
    condition = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Select dev, staging or prod."
  }
}
variable "enable_nat" {
  type = bool
  default = false
}
variable "enable_database" {
  type = bool
  default = false
}
variable "instance_type" {
  type = string
  default = "t3.micro"
}
variable "allowed_http_cidr" {
  type = string
  description = "Your own public IPv4 /32 for the HTTPS lab endpoint."
  validation {
    condition = can(cidrnetmask(var.allowed_http_cidr)) && endswith(var.allowed_http_cidr, "/32")
    error_message = "Provide a valid IPv4 /32."
  }
}
variable "desired_capacity" {
  type = number
  default = 1
  validation {
    condition = var.desired_capacity >= 1 && var.desired_capacity <= 3 && floor(var.desired_capacity) == var.desired_capacity
    error_message = "Capacity must be an integer from 1 to 3."
  }
}

variable "certificate_arn" {
  type = string
  description = "ARN of an issued ACM certificate in the deployment region."
}

variable "allowed_https_egress_cidrs" {
  type = list(string)
  description = "Approved IPv4 ranges for HTTPS egress to package repositories and AWS endpoints; no all-address route."
  validation {
    condition = length(var.allowed_https_egress_cidrs) > 0 && alltrue([for cidr in var.allowed_https_egress_cidrs : can(cidrnetmask(cidr)) && !endswith(cidr, "/0")])
    error_message = "Provide approved IPv4 CIDRs with a non-zero prefix length."
  }
}
