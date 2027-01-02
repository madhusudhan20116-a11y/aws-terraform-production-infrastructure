module "network" {
  source = "./modules/network"
  name = "${var.name}-${var.environment}"
  enable_nat = var.enable_nat
}
module "compute" {
  source = "./modules/compute"
  name = "${var.name}-${var.environment}"
  vpc_id = module.network.vpc_id
  public_subnets = module.network.public_subnets
  app_subnets = var.enable_nat ? module.network.private_subnets : module.network.public_subnets
  public_ip = !var.enable_nat
  allowed_http_cidr = var.allowed_http_cidr
  certificate_arn = var.certificate_arn
  allowed_https_egress_cidrs = var.allowed_https_egress_cidrs
  instance_type = var.instance_type
  desired_capacity = var.desired_capacity
}
module "database" {
  source = "./modules/database"
  enabled = var.enable_database
  name = "${var.name}-${var.environment}"
  vpc_id = module.network.vpc_id
  subnets = module.network.private_subnets
  app_sg = module.compute.app_sg
  multi_az = var.environment == "prod"
}
output "alb_dns" { value = module.compute.alb_dns }
output "ecr_repository_url" { value = module.compute.ecr_url }
output "autoscaling_group" { value = module.compute.asg_name }
output "db_endpoint" { value = module.database.endpoint }
