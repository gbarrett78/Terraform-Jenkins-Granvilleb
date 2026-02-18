#!/bin/bash
set -e

# Update system
yum update -y

# Install Java 17 (more compatible with modern Jenkins)
yum install java-17-amazon-corretto -y

# Add Jenkins repo and install
wget -O /etc/yum.repos.d/jenkins.repo https://pkg.jenkins.io/redhat-stable/jenkins.repo
rpm --import https://pkg.jenkins.io/redhat-stable/jenkins.io-2023.key
yum install jenkins -y

# Give Jenkins time to configure before starting
sleep 10

# Enable and start Jenkins
systemctl enable jenkins
systemctl start jenkins