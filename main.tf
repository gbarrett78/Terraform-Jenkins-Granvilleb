terraform {
  required_version = ">= 1.3.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">=5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# --- Default VPC ---
data "aws_vpc" "default" {
  default = true
}

# --- Default Subnets ---
data "aws_subnets" "default_vpc_subnets" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }

  filter {
    name = "availabilityZone"
    values = ["us-east-1a", "us-east-1b", "us-east-1c", "us-east-1d", "us-east-1f"]
  }
}

# --- Latest Amazon Linux 2 AMI ---
data "aws_ami" "amzn2" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

# --- Security Group: SSH from my IP, Jenkins UI on 8080 ---
resource "aws_security_group" "jenkins_sg" {
  name        = "jenkins-sg"
  description = "Allow SSH from my IP and Jenkins on 8080"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "SSH from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.my_ip_cidr]
  }

  ingress {
    description = "Jenkins UI"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "EC2 Instance Connect"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["18.206.107.24/29"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Project = "terraform-jenkins-granvilleb"
    Owner   = "granville"
  }
}

# --- Random suffix for unique S3 bucket name ---
resource "random_id" "suffix" {
  byte_length = 4
}

# --- S3 Bucket for Jenkins Artifacts (private) ---
resource "aws_s3_bucket" "jenkins_artifacts" {
  bucket        = "jenkins-artifacts-granville-${random_id.suffix.hex}"
  force_destroy = true

  tags = {
    Project = "terraform-jenkins-granvilleb"
    Owner   = "granville"
  }
}

# --- Block ALL public access ---
resource "aws_s3_bucket_public_access_block" "jenkins_artifacts_blocks" {
  bucket                  = aws_s3_bucket.jenkins_artifacts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --- Enable versioning ---
resource "aws_s3_bucket_versioning" "jenkins_artifacts_versioning" {
  bucket = aws_s3_bucket.jenkins_artifacts.id

  versioning_configuration {
    status = "Enabled"
  }
}

# --- Encryption at rest ---
resource "aws_s3_bucket_server_side_encryption_configuration" "jenkins_artifacts_sse" {
  bucket = aws_s3_bucket.jenkins_artifacts.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# --- EC2 Instance running Jenkins ---
resource "aws_instance" "jenkins" {
  ami                         = data.aws_ami.amzn2.id
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnets.default_vpc_subnets.ids[0]
  vpc_security_group_ids      = [aws_security_group.jenkins_sg.id]
  associate_public_ip_address = true
  key_name                    = var.key_name == "" ? null : var.key_name

  user_data = file("${path.module}/install_jenkins.sh")

  tags = {
    Name    = "jenkins-terraform"
    Project = "terraform-jenkins-granvilleb"
    Owner   = "granville"
  }
}

