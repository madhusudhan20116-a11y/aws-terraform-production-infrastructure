# Troubleshooting and interview preparation
- ALB unhealthy: inspect target health, instance status, cloud-init logs, Apache service and SG path ALB→EC2. Use SSM (no public SSH).
- SSM disconnected: check instance profile, agent status, DNS and egress to SSM endpoints.
- Private EC2 cannot download packages: inspect NAT routes for its AZ; verify NAT/EIP and DNS.
- RDS connection timeout: inspect DB availability, SG reference, subnet routes and app credential retrieval.
- Terraform lock: inspect who owns it; never force-unlock an active apply.
- Drift: terraform plan, compare observed change, import/repair via approved workflow.
- ASG scaling: inspect desired capacity, target tracking policies, alarm and activity history.
- Cleanup: ECR images or RDS deletion protection can intentionally prevent destruction; confirm safe backups before deleting lab-only data.

## Questions
1. Public vs private subnet? Routing to IGW distinguishes public; public IP and SG also matter.
2. Why two AZs? Isolate AZ failure; ALB targets and ASG span AZs; capacity one is not HA.
3. Terraform plan vs apply? Preview desired changes versus execution.
4. Why remote state? Shared state, versioning and locking reduce concurrent changes.
5. Why IAM roles? Temporary credentials rather than persistent access keys.
6. Why SG references? Restrict traffic by source workload group, not arbitrary CIDRs.
7. ASG vs ALB? ASG manages capacity; ALB routes requests and health checks.
8. Why NAT? Private subnet outbound connectivity; incurs charges.
9. What does Ansible do? Idempotent configuration inside hosts, complementing Terraform.
10. How make it production-ready? HTTPS, private workloads, shared external database, HA, backups, observability, rollout and change approvals.
