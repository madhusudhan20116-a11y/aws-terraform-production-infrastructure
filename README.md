# AWS Terraform infrastructure lab
Reusable network, compute and optional RDS modules with a separate S3 remote-state bootstrap. No resources are provisioned by CI.

```mermaid
flowchart TD
  User --> ALB[Public HTTPS ALB / restricted CIDR]
  ALB --> ASG[EC2 Auto Scaling Group]
  subgraph VPC[Two AZ VPC]
    ALB
    ASG
    NAT[Optional per-AZ NAT]
    DB[(Optional private RDS)]
    ASG --> DB
    ASG --> NAT
  end
  ASG --> ECR
  ASG --> SSM
  ALB --> CloudWatch
  Terraform --> S3[Encrypted state and lock]
```
Default lab: one EC2 in public subnets with public IP but only ALB ingress (no SSH); ALB restricted to your /32. NAT enabled: private instances with two NAT gateways. RDS optional, multi-AZ in prod environment. The ALB requires an existing issued ACM certificate and hostname matching that certificate; TLS terminates at the ALB, with HTTP on port 80 inside the VPC. The ASG boots a static Apache page so infrastructure can be tested independently. No real customer data. ALB, EC2, public IPv4, ECR, NAT, RDS, S3 and other services may incur charges. Even the default configuration is NOT free.

## Windows workflow
Install Terraform >=1.10, AWS CLI and WSL Ubuntu. Use your own AWS SSO role/profile, not hardcoded credentials. From PowerShell:
```powershell
terraform init -backend=false
terraform validate
Copy-Item terraform.tfvars.example terraform.tfvars
# Edit allowed ingress CIDR, region, ACM certificate ARN and approved HTTPS egress CIDRs
aws sts get-caller-identity
terraform plan -out=lab.tfplan
# STOP: review charges and resources before any apply.
# terraform apply lab.tfplan
# terraform output
# terraform destroy
```
After an approved deployment, configure an authorized DNS alias/CNAME for the certificate hostname to the ALB DNS output; access via that hostname using HTTPS. No certificate or DNS resource is created here. Plan may require AWS credentials and read access; it does not provision resources. Never apply before reviewing a current cost estimate and obtaining approval. Use a separate AWS sandbox/account. Set a budget alert in AWS Budgets before starting (alerts are not a hard cap). Run terraform destroy after the lab, then check EC2, ECR, RDS, NAT, EIP, ALB and CloudWatch for residual resources.

## Remote state
After approval, create a uniquely named state bucket with bootstrap: `terraform -chdir=bootstrap init` then plan/apply with `-var="bucket_name=YOUR_UNIQUE_BUCKET"`. Copy backend.tf.example to backend.tf, replace bucket and key; run terraform init -migrate-state. Separate environment directories/copies and state keys for dev/staging/prod; use separate approval and variable files. S3 lockfile prevents simultaneous writes if IAM permits lock operations. State remains sensitive; restrict bucket IAM. The bucket has prevent_destroy; clean it separately only after all dependent states are destroyed, backed up, and approved.

## Ansible / project 1 integration
Use WSL for Ansible. Syntax-check with `ansible-playbook -i ansible/inventory.ini.example ansible/site.yml --syntax-check`. On an authorized AL2023 instance through SSM, install Ansible and copy the example playbook/inventory, then execute locally there (the example localhost inventory is NOT for Windows/WSL execution). Verify Apache on port 80. To deploy the application to a single lab host, stop Apache, install Docker Compose, copy Project 1, configure .env and publish its proxy on port 80 for ALB traffic, then use its deploy script with ECR image URI. For ASG-wide application deployment, bake an AMI or extend launch-template bootstrap with ECR pull + external DB secrets, then initiate instance refresh. This latter integration is a documented next step, not an implemented automated rollout; do not use separate local databases on multiple ASG instances.

## Security / monitoring
IMDSv2, encrypted EBS/RDS/S3, private RDS, scoped ECR pull, immutable tags, SSM access and limited ALB ingress. CloudWatch unhealthy-target alarm has no SNS destination until configured. RDS credentials managed by Secrets Manager; add narrowly scoped retrieval to app role before integration. ALB ingress is HTTPS only; outbound ALB traffic is restricted to TCP/80 within VPC, and app egress to TCP/443 only for approved service CIDRs and TCP/5432 within VPC. Replace the example documentation-only CIDR with actual approved endpoint/package mirror ranges before applying. Plan connectivity for AL2023 repositories, SSM, ECR/S3 and other needed services; the example placeholder cannot reach them. For production prefer private VPC endpoints, S3 gateway endpoint, private mirror or controlled egress proxy. No endpoints/proxy are provisioned by this lab. Add DNS, access logs and secret rotation for real production. CI validates HCL and Ansible and scans configuration; no apply action.
See docs/operations.md for incidents and interview questions.
