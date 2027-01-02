variable "name" { type = string }
variable "vpc_id" { type = string }
variable "public_subnets" { type = list(string) }
variable "app_subnets" { type = list(string) }
variable "public_ip" { type = bool }
variable "allowed_http_cidr" { type = string }
variable "certificate_arn" { type = string }
variable "allowed_https_egress_cidrs" { type = list(string) }
variable "instance_type" { type = string }
variable "desired_capacity" { type = number }
data "aws_ssm_parameter" "ami" { name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64" }
resource "aws_security_group" "alb" {
  name_prefix = "${var.name}-alb-"
  vpc_id = var.vpc_id
  ingress {
    from_port = 443
    to_port = 443
    protocol = "tcp"
    cidr_blocks = [var.allowed_http_cidr]
  }
  egress {
    from_port = 80
    to_port = 80
    protocol = "tcp"
    cidr_blocks = ["10.20.0.0/16"]
  }
}
resource "aws_security_group" "app" {
  name_prefix = "${var.name}-app-"
  vpc_id = var.vpc_id
  ingress {
    from_port = 80
    to_port = 80
    protocol = "tcp"
    security_groups = [aws_security_group.alb.id]
  }
  egress {
    from_port = 443
    to_port = 443
    protocol = "tcp"
    cidr_blocks = var.allowed_https_egress_cidrs
  }
  egress {
    from_port = 5432
    to_port = 5432
    protocol = "tcp"
    cidr_blocks = ["10.20.0.0/16"]
  }
}
resource "aws_iam_role" "instance" {
  name_prefix = "${var.name}-"
  assume_role_policy = jsonencode({Version="2012-10-17",Statement=[{Effect="Allow",Principal={Service="ec2.amazonaws.com"},Action="sts:AssumeRole"}]})
}
resource "aws_iam_role_policy_attachment" "ssm" {
  role = aws_iam_role.instance.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}
resource "aws_ecr_repository" "app" {
  name = var.name
  image_tag_mutability = "IMMUTABLE"
  image_scanning_configuration { scan_on_push = true }
}
resource "aws_ecr_lifecycle_policy" "app" {
  repository = aws_ecr_repository.app.name
  policy = jsonencode({rules=[{rulePriority=1,description="Retain last 20 images",selection={tagStatus="any",countType="imageCountMoreThan",countNumber=20},action={type="expire"}}]})
}
resource "aws_iam_role_policy" "ecr_read" {
  role = aws_iam_role.instance.id
  policy = jsonencode({Version="2012-10-17",Statement=[
    {Effect="Allow",Action=["ecr:GetAuthorizationToken"],Resource="*"},
    {Effect="Allow",Action=["ecr:BatchGetImage","ecr:GetDownloadUrlForLayer","ecr:BatchCheckLayerAvailability"],Resource=aws_ecr_repository.app.arn}
  ]})
}
resource "aws_iam_instance_profile" "app" {
  name_prefix = "${var.name}-"
  role = aws_iam_role.instance.name
}
resource "aws_launch_template" "app" {
  name_prefix = "${var.name}-"
  image_id = data.aws_ssm_parameter.ami.value
  instance_type = var.instance_type
  iam_instance_profile { name = aws_iam_instance_profile.app.name }
  metadata_options {
    http_endpoint = "enabled"
    http_tokens = "required"
  }
  network_interfaces {
    associate_public_ip_address = var.public_ip
    security_groups = [aws_security_group.app.id]
  }
  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      encrypted = true
      volume_size = 12
      volume_type = "gp3"
      delete_on_termination = true
    }
  }
  user_data = base64encode(<<-SCRIPT
#!/bin/bash
set -eux
dnf install -y httpd docker
systemctl enable --now docker httpd
printf '<h1>Threadline AWS infrastructure lab</h1>' > /var/www/html/index.html
SCRIPT
  )
  update_default_version = true
}
resource "aws_lb" "app" {
  name = var.name
  load_balancer_type = "application"
  security_groups = [aws_security_group.alb.id]
  subnets = var.public_subnets
  drop_invalid_header_fields = true
}
resource "aws_lb_target_group" "app" {
  name = var.name
  port = 80
  protocol = "HTTP"
  vpc_id = var.vpc_id
  health_check {
    path = "/"
    matcher = "200"
    healthy_threshold = 2
  }
}
resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.app.arn
  port = 443
  protocol = "HTTPS"
  certificate_arn = var.certificate_arn
  ssl_policy = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  default_action {
    type = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}
resource "aws_autoscaling_group" "app" {
  name = var.name
  min_size = 1
  max_size = 3
  desired_capacity = var.desired_capacity
  vpc_zone_identifier = var.app_subnets
  target_group_arns = [aws_lb_target_group.app.arn]
  health_check_type = "ELB"
  health_check_grace_period = 300
  launch_template {
    id = aws_launch_template.app.id
    version = "$Latest"
  }
}
resource "aws_autoscaling_policy" "cpu" {
  name = "target-cpu"
  autoscaling_group_name = aws_autoscaling_group.app.name
  policy_type = "TargetTrackingScaling"
  target_tracking_configuration {
    predefined_metric_specification { predefined_metric_type = "ASGAverageCPUUtilization" }
    target_value = 60
  }
}
resource "aws_cloudwatch_metric_alarm" "unhealthy" {
  alarm_name = "${var.name}-unhealthy-target"
  namespace = "AWS/ApplicationELB"
  metric_name = "UnHealthyHostCount"
  statistic = "Maximum"
  period = 60
  evaluation_periods = 2
  threshold = 0
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data = "notBreaching"
  dimensions = { LoadBalancer = aws_lb.app.arn_suffix, TargetGroup = aws_lb_target_group.app.arn_suffix }
}
output "app_sg" { value = aws_security_group.app.id }
output "alb_dns" { value = aws_lb.app.dns_name }
output "ecr_url" { value = aws_ecr_repository.app.repository_url }
output "asg_name" { value = aws_autoscaling_group.app.name }
