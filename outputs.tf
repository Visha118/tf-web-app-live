# output "ec2_instance_public_ip_address" {
#   value = aws_instance.public.public_ip
# }

# output "private_key_path" {
#   value = local_file.private_key_pem.filename
# }

output "app_url" {
  value = "http://${aws_instance.public.public_ip}:8080"
}