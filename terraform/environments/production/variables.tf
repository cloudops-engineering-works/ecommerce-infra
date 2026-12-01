
variable "aws_region" {
  description = "AWS region where the infrastructure will be deployed"
  type        = string
  default     = "ap-south-1"
}


variable "kubernetes_ami_id" {
  description = "AMI ID for Kubernetes EC2 instances"
  type        = string
}