variable "enabled" { type = bool }
variable "name" { type = string }
variable "vpc_id" { type = string }
variable "subnets" { type = list(string) }
variable "app_sg" { type = string }
variable "multi_az" { type = bool }
resource "aws_db_subnet_group" "db" {
  count = var.enabled ? 1 : 0
  name = var.name
  subnet_ids = var.subnets
}
resource "aws_security_group" "db" {
  count = var.enabled ? 1 : 0
  name_prefix = "${var.name}-db-"
  vpc_id = var.vpc_id
  ingress {
    from_port = 5432
    to_port = 5432
    protocol = "tcp"
    security_groups = [var.app_sg]
  }
}
resource "aws_db_instance" "db" {
  count = var.enabled ? 1 : 0
  identifier = var.name
  engine = "postgres"
  engine_version = "16"
  instance_class = "db.t4g.micro"
  allocated_storage = 20
  storage_encrypted = true
  db_name = "shop"
  username = "shopadmin"
  manage_master_user_password = true
  db_subnet_group_name = aws_db_subnet_group.db[0].name
  vpc_security_group_ids = [aws_security_group.db[0].id]
  publicly_accessible = false
  multi_az = var.multi_az
  backup_retention_period = 7
  deletion_protection = var.multi_az
  skip_final_snapshot = !var.multi_az
  final_snapshot_identifier = var.multi_az ? "${var.name}-final" : null
}
output "endpoint" { value = try(aws_db_instance.db[0].endpoint, null) }
