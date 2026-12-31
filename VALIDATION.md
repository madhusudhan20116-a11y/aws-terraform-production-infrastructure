Terraform and Ansible are not installed in the build workspace. Their init, validate, plan, syntax-check and AWS runtime are not executed. CI includes those static checks. No cloud resources were provisioned; no cost incurred by this build. Provider availability, account quotas, region availability and actual deployment must be tested by the owner.

Ansible playbook and workflow YAML parsed successfully using PyYAML (not an Ansible semantic check).
