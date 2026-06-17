variable "aws_region" {
  default = "ap-south-1"
}
variable "vpc_id" {}
variable "vpc_cidr" {
  default = "10.0.0.0/16"
}
variable "subnet_id" {}
variable "ami_id" {}
variable "instance_type" {
  default = "t3.medium"
}
variable "key_name" {}
variable "replica_count" {
  default = 1
}
