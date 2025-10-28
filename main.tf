//What all do I need here? for my project
//create vpc - DONE
//create public subnet - DONE
//create security group - DONE
//create public ec2 instance
//on public ec2 instance, run scripts - to setup springboot app, upload the code - first manual, then, in automated fashion
//s3 backend
//create a good readme
//create notes, write the answer to questions in notes in formatted manner - for ease of future access

//creating vpc resource
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16" //needs more understanding - how this works?
  enable_dns_support   = true          //needs more understanding - how this works?
  enable_dns_hostnames = true          //needs more understanding - how this works?

  tags = {
    name = "main-vpc"
    app  = "tf-web-app-live"
  }
}

# Create an Internet Gateway to allow internet access to the VPC
# Purpose: Enables resources in public subnets (e.g., EC2 instance) to communicate with the internet for SSH and app access
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id # Attaches the Internet Gateway to the VPC

  tags = {
    name = "main-igw"
    app  = "tf-web-app-live"
  }
}

//create public subnet
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24" //needs more understanding - how this works?
  availability_zone       = "us-east-1a"  //need to understand it's significance
  map_public_ip_on_launch = true          //need to understand it's significance

  tags = {
    name = "public-subnet"
    app  = "tf-web-app-live"
  }

}

# Create a route table to define traffic routing for the public subnet
# Purpose: Directs internet-bound traffic from the subnet to the Internet Gateway, enabling SSH and app access
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    name = "public-route-table"
    app  = "tf-web-app-live"
  }
}

# Associate the route table with the public subnet
# Purpose: Ensures the public subnet uses the route table to route traffic to the internet
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}


//create security group - to control outbound and inbound traffic
resource "aws_security_group" "name" {
  name   = "app-sg"
  vpc_id = aws_vpc.main.id

  ingress { //needs more understanding - how this works?
    description = "access from anywhere"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress { //needs more understanding - how this works?
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    name = "app-sg"
    app  = "tf-web-app-live"
  }

}

//create public ec2 instance
resource "aws_instance" "public" {
  //what kind of pre-installed software/operating system I need?
  ami = "ami-0c94855ba95c71c99"
  //what hardware configuration do I need?
  instance_type = "t2.micro"

  //to connect to ec2 instance via SSH -- I need to setup key pair also
  key_name = aws_key_pair.generated_key.key_name

  #I am not able to connect to host, without using below attributes?
  subnet_id                   = aws_subnet.public.id
  vpc_security_group_ids      = [aws_security_group.name.id]
  associate_public_ip_address = true

  tags = {
    name = "public-host"
    app  = "tf-web-app-live"
  }

  //what script do I want to run? -- don't do it now, for now run the machine - on the machine perform the steps manually
  //later write here script
  # Connection block for provisioners
  connection { #What is the purpose of connection block?
    type        = "ssh"
    user        = "ec2-user"
    private_key = tls_private_key.ssh_key.private_key_pem #file(local_file.private_key_pem.filename)
    host        = self.public_ip                          #What is self?
    timeout     = "2m"
  }

  #Install Java 17
  provisioner "remote-exec" {
    inline = [
      "sudo yum install -y java-17-amazon-corretto",
      "java -version" #Verify installation
    ]
  }

  #Copy the jar file
  provisioner "file" {
    source      = "C:/Users/VISHAL/OneDrive/Desktop/vishal/devops/terraform/projects/hello-world/target/hello-world-0.0.1-SNAPSHOT.jar" #simplify jar file path and jar file name
    destination = "/home/ec2-user/hello-world-0.0.1-SNAPSHOT.jar"                                                                       #simplify this jar filename in future
  }

  # #Run the jar file
  # provisioner "remote-exec" {
  #   inline = [
  #     "java -jar /home/ec2-user/hello-world-0.0.1-SNAPSHOT.jar &",
  #     "sleep 5",           # Wait to ensure the process starts
  #     "ps aux | grep java" # Verify the process is running
  #   ]
  # }

  # Run JAR as persistent systemd service
  provisioner "remote-exec" {
    inline = [
      "sudo tee /etc/systemd/system/hello-world.service > /dev/null <<'EOF'",
      "[Unit]",
      "Description=Hello World Spring Boot App",
      "After=network.target",
      "[Service]",
      "User=ec2-user",
      "WorkingDirectory=/home/ec2-user",
      "ExecStart=/usr/bin/java -jar /home/ec2-user/hello-world-0.0.1-SNAPSHOT.jar",
      "SuccessExitStatus=143",
      "Restart=always",
      "RestartSec=10",
      "[Install]",
      "WantedBy=multi-user.target",
      "EOF",

      "sudo systemctl daemon-reload",
      "sudo systemctl enable hello-world.service",
      "sudo systemctl start hello-world.service",

      "sleep 10",
      "echo 'Service status:'",
      "sudo systemctl status hello-world.service --no-pager | cat"
    ]
  }

  depends_on = [aws_key_pair.generated_key]

}

#Copy jar file from local machine to ec2 instance
# resource "null_resource" "copy_jar" {
#   depends_on = [aws_instance.public]

#   provisioner "local-exec" {
#     command = <<EOF
#     scp -i terraform-key.pem C:/Users/VISHAL/OneDrive/Desktop/vishal/devops/terraform/projects/hello-world/target/hello-world-0.0.1-SNAPSHOT.jar ec2-user@${aws_instance.public.public_ip}:/home/ec2-user/
#     EOF
#   }
# }

#creating key pair to connect to ec2 instance via SSH
resource "tls_private_key" "ssh_key" { // What is the significance of this resource and the attributes that we have added?
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "aws_key_pair" "generated_key" { // What is the significance of this resource and the attributes that we have added? - Write the answer in notes
  key_name   = "terraform-key"
  public_key = tls_private_key.ssh_key.public_key_openssh #public key
}

resource "local_file" "private_key_pem" {
  filename        = "${path.module}/terraform-key.pem" #What is the meaning of ${path.module}?
  content         = tls_private_key.ssh_key.private_key_pem
  file_permission = "0400" #What is the meaning of this value? "0400"
}