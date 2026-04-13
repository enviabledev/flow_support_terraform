variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-west-1"
}

variable "project_name" {
  description = "Project name for resource naming"
  type        = string
  default     = "enviable-whatsapp"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t4g.micro" # Free tier eligible for 12 months
}

variable "ssh_key_name" {
  description = "Name of existing EC2 key pair for SSH access"
  type        = string
}

variable "your_ip" {
  description = "Your IP address for SSH access (e.g. 203.0.113.50/32). Find it at whatismyip.com"
  type        = string
}

# ---- App secrets (passed to the instance via user data) ----

variable "twilio_account_sid" {
  type      = string
  sensitive = true
}

variable "twilio_auth_token" {
  type      = string
  sensitive = true
}

variable "twilio_whatsapp_number" {
  description = "e.g. whatsapp:+2348133629929"
  type        = string
}

variable "jwt_secret" {
  type      = string
  sensitive = true
}

variable "db_password" {
  description = "PostgreSQL password for the Docker container"
  type        = string
  sensitive   = true
}
