# 1. PROVIDER - Cine face treaba?
# Îi spunem că vrem să lucrăm cu AWS în regiunea Stockholm.
provider "aws" {
  region = "eu-north-1"
}

# 2. RESURSA - Ce vrem să construim?
# "aws_vpc" este tipul resursei (fix).
# "vpc_proiect" este numele intern dat de noi (poți pune orice nume vrei).
resource "aws_vpc" "vpc_proiect" {
  cidr_block = "10.0.0.0/16"  # Adresa rețelei

  tags = {
    Name = "VPC-Creat-Cu-Cod"  # Numele care apare în consola AWS
  }
}

# 3. SUBNET  PUBLIC - Creăm o subrețea publică
resource "aws_subnet" "subnet_public" {
  # LINIA CRITICĂ: Aici facem legătura cu VPC-ul de mai sus.
  # Sintaxa: tip_resursa.nume_resursa.id
  vpc_id = aws_vpc.vpc_proiect.id

  # Definim adresa IP a subnetului (trebuie să fie o parte din 10.0.0.0/16)
  cidr_block = "10.0.1.0/24"

  # Alegem zona de disponibilitate (Stockholm are a, b, c)
  availability_zone = "eu-north-1a"

  # Setare magică: Orice server lansat aici primește automat IP Public
  map_public_ip_on_launch = true

  tags = {
    Name = "Subnet-Public-Terraform"
  }
}

#4 SUBNET PRIVAT -Cream o subretea privata
resource "aws_subnet" "subnet_privat" {
  vpc_id = aws_vpc.vpc_proiect.id
  cidr_block = "10.0.2.0/24"
  availability_zone = "eu-north-1a"
  map_public_ip_on_launch = false
  tags = {
    Name = "Subnet-Privat-Terraform"
  }
}
#5 INTERNET GATEWAY - Cream un internet gateway
resource "aws_internet_gateway" "internet_gateway" {
  vpc_id = aws_vpc.vpc_proiect.id
  tags = {
    Name = "Internet-Gateway-Terraform"
  }
}
#6 Route table
resource "aws_route_table" "route_table" {
  vpc_id = aws_vpc.vpc_proiect.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.internet_gateway.id
  }
  tags = {
    Name = "Route-Table-Terraform"
  }
}     
#7 ROUTE TABLE ASSOCIATION
resource "aws_route_table_association" "route_table_association" {
  subnet_id = aws_subnet.subnet_public.id
  route_table_id = aws_route_table.route_table.id
}
#8 SECURITY GROUP 
resource "aws_security_group" "sg_web" {
  name        = "web-sg-terraform"
  description = "Permite SSH si HTTP"
  vpc_id      = aws_vpc.vpc_proiect.id

  # Ingress (Intrare) - SSH
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Deschidem catre toata lumea (pentru test)
  }

  # Ingress (Intrare) - HTTP
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Egress (Ieșire) - Serverul trebuie sa poata vorbi cu exteriorul
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # -1 inseamna toate protocoalele
    cidr_blocks = ["0.0.0.0/0"]
  }
}
#9 finding last version of UBUNTU
data "aws_ami" "ubuntu" {
  most_recent = true
  owners = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }
}

# 10. Serverul Efectiv
resource "aws_instance" "server_web" {
  ami           = data.aws_ami.ubuntu.id
  instance_type = "t3.micro"

  # Il punem in subnetul public creat de noi
  subnet_id              = aws_subnet.subnet_public.id
  
  # Ii atasam Security Group-ul creat mai sus
  vpc_security_group_ids = [aws_security_group.sg_web.id]

  # Cheia ta SSH (Trebuie sa existe deja in consola AWS la Key Pairs)
  key_name = "my-aws-key" 

  tags = {
    Name = "Server-Creat-Cu-Terraform"
  }
}

# 11. Output - Sa ne arate IP-ul la final
output "ip_public" {
  value = aws_instance.server_web.public_ip
}
