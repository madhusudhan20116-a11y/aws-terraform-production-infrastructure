Terraform and Ansible are not installed in the build workspace. Their init, validate, plan, syntax-check and AWS runtime are not executed. CI includes those static checks. No cloud resources were provisioned; no cost incurred by this build. Provider availability, account quotas, region availability and actual deployment must be tested by the owner.

Ansible playbook and workflow YAML parsed successfully using PyYAML (not an Ansible semantic check).

GitHub Actions initial run failed before executing tests because the obsolete Trivy action tag could not resolve. Updated to the immutable v0.36.0 release and Ubuntu 24.04; rerun status must be checked on Actions.

Second CI run passed Terraform root/bootstrap validation and Ansible syntax check, but Trivy rejected HTTP listener and unrestricted egress. HTTPS with an existing ACM certificate and port-limited egress were implemented; rerun required. No apply.

Third CI run validated Terraform and Ansible again, but the scanner flagged HTTPS egress to all addresses. Replaced it with a required allowlist of approved HTTPS service ranges (documentation-only example). Confirm real network reachability before applying.
