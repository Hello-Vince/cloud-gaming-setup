output "instance_id" {
  description = "ID of the gaming EC2 instance"
  value       = aws_instance.gaming_instance.id
}

output "instance_public_ip" {
  description = "Public IP address of the gaming instance"
  value       = aws_eip.gaming_eip.public_ip
}

output "instance_private_ip" {
  description = "Private IP address of the gaming instance"
  value       = aws_instance.gaming_instance.private_ip
}

output "ssh_connection_string" {
  description = "SSH connection string for the instance"
  value       = "ssh -i ~/.ssh/${var.key_pair_name}.pem ubuntu@${aws_eip.gaming_eip.public_ip}"
}

output "gaming_connection_info" {
  description = "Information for connecting to gaming session"
  value = {
    public_ip         = aws_eip.gaming_eip.public_ip
    gaming_username   = var.gaming_user
    parsec_port       = "8000"
    steam_ports       = "27031-27036"
  }
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.gaming_vpc.id
}

output "security_group_id" {
  description = "ID of the security group"
  value       = aws_security_group.gaming_sg.id
}

output "games_volume_id" {
  description = "ID of the persistent games volume"
  value       = aws_ebs_volume.gaming_data.id
}

output "games_volume_size" {
  description = "Size of the persistent games volume in GB"
  value       = var.games_volume_size
}
