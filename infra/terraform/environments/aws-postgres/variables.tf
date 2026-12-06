variable "project_name" {
  description = "Prefix used to locate the application VPC and EKS cluster."
  type        = string
  default     = "postech"
}

variable "environment" {
  description = "Environment name used in resource names and tags."
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "AWS region containing the application VPC and EKS cluster."
  type        = string
  default     = "us-east-1"
}

variable "database_instance_class" {
  description = "RDS instance class for the non-production PostgreSQL database."
  type        = string
  default     = "db.t4g.micro"
}

variable "database_name" {
  description = "Initial PostgreSQL database name."
  type        = string
  default     = "postech"
}

variable "database_username" {
  description = "Master username managed by RDS; its password is stored in Secrets Manager."
  type        = string
  default     = "postech_admin"
}

variable "backup_retention_period" {
  description = "Number of days to retain automated RDS backups (1-35)."
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_period >= 1 && var.backup_retention_period <= 35
    error_message = "backup_retention_period must be between 1 and 35 days."
  }
}
