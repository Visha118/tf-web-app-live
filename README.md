How to connect to ec2 instance?
Replace <EC2_PUBLIC_IP> with your created ec2 instance public ip (from terraform output variable `instance_public_ip` value) and run the below command in terminal
ssh -i terraform-key.pem ec2-user@<EC2_PUBLIC_IP>
#What's the meaning of the above command - individual components?