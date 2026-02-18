output "jenkins_public_ip" {
  description = "Public IP of the Jenkins EC2 instance"
  value       = aws_instance.jenkins.public_ip
}

output "jenkins_url" {
  description = "Jenkins UI URL"
  value       = "http://${aws_instance.jenkins.public_ip}:8080"
}

output "s3_bucket_name" {
  description = "Name of the Jenkins artifacts S3 bucket"
  value       = aws_s3_bucket.jenkins_artifacts.id
}