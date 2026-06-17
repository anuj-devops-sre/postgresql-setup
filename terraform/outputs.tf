output "primary_public_ip" {
  value = aws_instance.postgres_primary.public_ip
}

output "primary_private_ip" {
  value = aws_instance.postgres_primary.private_ip
}

output "replica_public_ips" {
  value = aws_instance.postgres_replica[*].public_ip
}
