# EKS Private Cluster with AWS Client VPN using Terraform

This project creates a fresh Amazon EKS cluster from scratch using Terraform.

The purpose of this project is to avoid manually creating EKS, VPC, networking, security groups, node groups, and private cluster access every time. This repository creates a dedicated VPC, private EKS cluster, managed worker nodes, AWS Client VPN access, and a modular Kubernetes folder structure.

---

## What This Project Creates

This Terraform project creates:

- Dedicated VPC for EKS
- Public subnets
- Private subnets
- Internet Gateway
- NAT Gateway for private subnet outbound internet access
- EKS cluster
- EKS managed node group
- EKS add-ons:
  - VPC CNI
  - CoreDNS
  - kube-proxy
  - EKS Pod Identity Agent
- Cluster security group rules
- Node security group rules
- AWS Client VPN endpoint
- Client VPN authorization rule
- Client VPN subnet associations
- Private EKS API access through VPN
- Modular Kubernetes folder structure for future workloads

---

## Architecture Overview

The EKS cluster is created inside a dedicated VPC.

The EKS API endpoint is private, so it is not directly accessible from the public internet. To access the cluster from your local machine, you connect to AWS Client VPN first. After VPN connection is active, your local machine can access the private EKS endpoint and run `kubectl` commands.

Basic flow:

```text
Local Machine
     |
     | AWS Client VPN
     |
Dedicated VPC
     |
Private EKS API Endpoint
     |
EKS Managed Worker Nodes
```

---

## Project Structure

```text
eks-private-vpn-iac/
├── modules/
│   ├── vpc/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   ├── eks/
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   │
│   └── client-vpn/
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
│
├── kubernetes/
│   ├── namespaces/
│   ├── workloads/
│   ├── services/
│   └── ingress/
│
├── scripts/
│   └── render-client-vpn-config.sh
│
├── main.tf
├── variables.tf
├── outputs.tf
├── providers.tf
├── versions.tf
├── locals.tf
├── terraform.tfvars.example
├── .gitignore
└── README.md
```

---

## Prerequisites

Install the following tools before using this project:

```text
Terraform
AWS CLI
kubectl
AWS VPN Client or OpenVPN Client
Git
```

Verify tools:

```powershell
terraform version
aws --version
kubectl version --client
git --version
```

---

## AWS Authentication

Use an AWS CLI profile instead of hardcoding AWS access keys in Terraform files.

Configure your AWS profile:

```powershell
aws configure --profile sandbox-admin
```

Verify access:

```powershell
aws sts get-caller-identity --profile sandbox-admin
```

For the current PowerShell session:

```powershell
$env:AWS_PROFILE="sandbox-admin"
```

Replace `sandbox-admin` with your actual AWS profile name.

---

## Important Security Notes

Never commit sensitive files to GitHub.

Do not commit:

```text
terraform.tfvars
terraform.tfstate
terraform.tfstate.backup
.terraform/
*.tfplan
*.ovpn
*.key
*.pem
*.crt
*.csr
```

These files may contain local state, sensitive values, VPN certificates, private keys, or generated plans.

---

## Recommended `.gitignore`

Use this `.gitignore` before pushing to GitHub:

```gitignore
# Terraform
.terraform/
*.tfstate
*.tfstate.*
*.tfplan
crash.log
crash.*.log
override.tf
override.tf.json
*_override.tf
*_override.tf.json

# Terraform variable files
terraform.tfvars
*.auto.tfvars
*.auto.tfvars.json

# VPN and certificate files
*.ovpn
*.key
*.pem
*.crt
*.csr
client-vpn-full.ovpn

# OS and IDE files
.DS_Store
Thumbs.db
.vscode/
.idea/
```

Note: You may choose to commit `.terraform.lock.hcl` for provider version consistency. If you want to commit it, do not add `.terraform.lock.hcl` to `.gitignore`.

---

## Terraform Variables

Copy the example variable file:

```powershell
cp terraform.tfvars.example terraform.tfvars
```

Update `terraform.tfvars`:

```hcl
aws_region  = "us-east-1"
aws_profile = "sandbox-admin"

project_name = "eks-private-vpn"
environment  = "dev"

vpc_cidr = "10.60.0.0/16"

cluster_endpoint_public_access = false

client_vpn_client_cidr = "172.16.0.0/22"
```

Use your own AWS profile name and region as needed.

---

## Initialize Terraform

From the project root:

```powershell
terraform init
```

Format files:

```powershell
terraform fmt -recursive
```

Validate Terraform code:

```powershell
terraform validate
```

---

## Create the EKS Cluster

Preview the resources:

```powershell
terraform plan -out=eks-plan
```

Apply the saved plan:

```powershell
terraform apply eks-plan
```

Or apply directly:

```powershell
terraform apply
```

When Terraform asks for confirmation, type:

```text
yes
```

---

## Terraform Outputs

After successful apply, check outputs:

```powershell
terraform output
```

Important outputs:

```text
cluster_name
cluster_endpoint
client_vpn_endpoint_id
vpc_id
private_subnet_ids
```

Store the cluster name in PowerShell:

```powershell
$clusterName = terraform output -raw cluster_name
```

Store the Client VPN endpoint ID:

```powershell
$cvpn = terraform output -raw client_vpn_endpoint_id
```

---

## Generate Client VPN Config

If using Git Bash or WSL:

```bash
./scripts/render-client-vpn-config.sh us-east-1 $(terraform output -raw client_vpn_endpoint_id)
```

This generates:

```text
client-vpn-full.ovpn
```

Import `client-vpn-full.ovpn` into AWS VPN Client or OpenVPN Client.

Then connect the VPN.

---

## Access the Private EKS Cluster

Because the EKS API endpoint is private, connect the VPN first.

After VPN is connected, update kubeconfig:

```powershell
aws eks update-kubeconfig --region us-east-1 --name $clusterName --profile sandbox-admin
```

If your AWS profile is already exported in the shell:

```powershell
aws eks update-kubeconfig --region us-east-1 --name $clusterName
```

Verify access:

```powershell
kubectl get nodes
```

Expected output:

```text
NAME                           STATUS   ROLES    AGE   VERSION
ip-10-60-10-xx.ec2.internal    Ready    <none>   10m   v1.xx.x
ip-10-60-11-xx.ec2.internal    Ready    <none>   10m   v1.xx.x
```

Check all resources:

```powershell
kubectl get all -A
```

---

## Validate VPN Routing

If `kubectl get nodes` times out, first check if your machine has a route to the VPC CIDR.

```powershell
route print | findstr 10.60
```

Expected example:

```text
10.60.0.0      255.255.0.0      172.16.0.129      172.16.0.130
```

Check Client VPN routes:

```powershell
$cvpn = terraform output -raw client_vpn_endpoint_id

aws ec2 describe-client-vpn-routes `
  --region us-east-1 `
  --client-vpn-endpoint-id $cvpn `
  --profile sandbox-admin
```

Check Client VPN authorization rules:

```powershell
aws ec2 describe-client-vpn-authorization-rules `
  --region us-east-1 `
  --client-vpn-endpoint-id $cvpn `
  --profile sandbox-admin
```

Expected authorization rule:

```text
DestinationCidr = 10.60.0.0/16
Status          = active
AccessAll       = true
```

---

## Important AWS Client VPN Security Group Note

AWS Client VPN uses source NAT for IPv4 traffic.

That means the EKS cluster may see traffic from the Client VPN associated private subnet CIDRs, not directly from the VPN client CIDR.

Example:

```text
VPN client CIDR:      172.16.0.0/22
EKS VPC CIDR:         10.60.0.0/16
Private subnet CIDRs: 10.60.10.0/24, 10.60.11.0/24
```

So the EKS cluster security group should allow traffic from the private subnet CIDRs used by Client VPN target network associations.

This project handles that using:

```hcl
client_vpn_source_cidrs = local.private_subnet_cidrs
```

This is required to avoid this common timeout error:

```text
dial tcp 10.60.x.x:443: i/o timeout
```

---

## Kubernetes Folder Usage

The `kubernetes/` folder is kept modular for future workloads.

Suggested structure:

```text
kubernetes/
├── namespaces/
│   └── namespace.yaml
├── workloads/
│   └── deployment.yaml
├── services/
│   └── service.yaml
└── ingress/
    └── ingress.yaml
```

Apply future manifests:

```powershell
kubectl apply -f kubernetes/namespaces/
kubectl apply -f kubernetes/workloads/
kubectl apply -f kubernetes/services/
kubectl apply -f kubernetes/ingress/
```

If YAML files are directly inside `kubernetes/`, then this works:

```powershell
kubectl apply -f kubernetes/
```

If the `kubernetes/` folder contains only subfolders, apply each subfolder separately.

---

## Check Cluster Before Destroy

Before destroying Terraform resources, check if any application resources exist.

```powershell
kubectl get nodes
kubectl get all
kubectl get all -A
kubectl get svc -A
```

If only default EKS resources exist and there are no `LoadBalancer` services, you can safely run Terraform destroy.

Example safe output:

```text
default       service/kubernetes                  ClusterIP
kube-system   service/kube-dns                    ClusterIP
kube-system   service/eks-extension-metrics-api   ClusterIP
```

If there are any services with type `LoadBalancer`, delete them first:

```powershell
kubectl delete svc <service-name> -n <namespace>
```

Example:

```powershell
kubectl delete svc my-app-service -n default
```

Wait a few minutes for AWS load balancers and ENIs to be deleted.

---

## Destroy the Cluster and All Resources

Do not use a normal apply plan like `eks-plan` for destroy.

Use `eks-plan` only for apply if it was created using:

```powershell
terraform plan -out=eks-plan
```

For destroy, create a separate destroy plan:

```powershell
terraform plan -destroy -out=destroy-plan
```

Apply the destroy plan:

```powershell
terraform apply destroy-plan
```

Or destroy directly:

```powershell
terraform destroy
```

When Terraform asks for confirmation, type:

```text
yes
```

---

## Cleanup After Destroy

Only after `terraform destroy` is completed successfully, remove local generated files if needed:

```powershell
Remove-Item -Recurse -Force .terraform
Remove-Item terraform.tfstate*
Remove-Item *.tfplan
Remove-Item *.ovpn
```

Do not delete `terraform.tfstate` before running destroy.

Terraform needs the state file to know which AWS resources it created.

---

## Common Issues and Fixes

### 1. Unsupported argument `security_groups`

Error:

```text
Unsupported argument: security_groups
```

Cause:

`security_groups` is not valid inside:

```hcl
aws_ec2_client_vpn_network_association
```

Fix:

Remove this line from the Client VPN network association resource:

```hcl
security_groups = [aws_security_group.client_vpn.id]
```

Security groups should be attached to:

```hcl
aws_ec2_client_vpn_endpoint
```

Example:

```hcl
resource "aws_ec2_client_vpn_endpoint" "this" {
  vpc_id             = var.vpc_id
  security_group_ids = [aws_security_group.client_vpn.id]
}
```

---

### 2. Invalid `for_each` argument for subnet IDs

Error:

```text
Invalid for_each argument
```

Cause:

Terraform cannot use subnet IDs as `for_each` keys if those subnet IDs are created during apply.

Fix:

Use static index-based keys:

```hcl
resource "aws_ec2_client_vpn_network_association" "this" {
  for_each = {
    for subnet_index, subnet_id in var.subnet_ids : subnet_index => subnet_id
  }

  client_vpn_endpoint_id = aws_ec2_client_vpn_endpoint.this.id
  subnet_id              = each.value
}
```

---

### 3. Invalid `count` argument in EKS managed node group module

Error:

```text
Invalid count argument
```

Cause:

Unnecessary module-level `depends_on` can make Terraform treat module values as unknown during plan.

Fix:

Do not use this inside the EKS module block:

```hcl
depends_on = [module.vpc, module.client_vpn]
```

Terraform already understands dependencies through module inputs:

```hcl
vpc_id             = module.vpc.vpc_id
private_subnet_ids = module.vpc.private_subnet_ids
```

---

### 4. `kubectl get nodes` timeout

Error:

```text
dial tcp 10.60.x.x:443: i/o timeout
```

Cause:

The private EKS API endpoint is not reachable from your local machine.

Check VPN route:

```powershell
route print | findstr 10.60
```

Check Client VPN routes:

```powershell
aws ec2 describe-client-vpn-routes `
  --region us-east-1 `
  --client-vpn-endpoint-id $cvpn `
  --profile sandbox-admin
```

Check authorization rules:

```powershell
aws ec2 describe-client-vpn-authorization-rules `
  --region us-east-1 `
  --client-vpn-endpoint-id $cvpn `
  --profile sandbox-admin
```

Also ensure the EKS security group allows traffic from Client VPN source CIDRs, usually the associated private subnet CIDRs.

---

## Useful Commands

Terraform:

```powershell
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
terraform output
terraform plan -destroy
terraform destroy
```

AWS:

```powershell
aws sts get-caller-identity --profile sandbox-admin
aws eks update-kubeconfig --region us-east-1 --name <cluster-name> --profile sandbox-admin
```

Kubernetes:

```powershell
kubectl get nodes
kubectl get all
kubectl get all -A
kubectl get svc -A
```

VPN:

```powershell
route print | findstr 10.60
```

---

## Recommended GitHub Push Steps

Initialize Git repository:

```powershell
git init
```

Check files:

```powershell
git status
```

Add safe files:

```powershell
git add .
```

Commit:

```powershell
git commit -m "Add Terraform IaC for private EKS cluster with AWS Client VPN"
```

Create a new empty GitHub repository, then connect remote:

```powershell
git remote add origin https://github.com/<your-username>/<your-repo-name>.git
```

Push:

```powershell
git branch -M main
git push -u origin main
```

Before pushing, confirm sensitive files are not staged:

```powershell
git status
```

Make sure these are not included:

```text
terraform.tfvars
terraform.tfstate
terraform.tfstate.backup
.terraform/
*.tfplan
*.ovpn
*.key
*.pem
*.crt
```

---

## Future Improvements

Possible future enhancements:

- Remote Terraform backend using S3 and DynamoDB
- Separate environments such as dev, qa, and prod
- GitHub Actions pipeline for Terraform plan and apply
- AWS Load Balancer Controller
- ExternalDNS
- cert-manager
- Argo CD
- Kubernetes application deployment examples
- Private container registry integration
- CloudWatch logging and monitoring
- IAM Roles for Service Accounts
- EKS Pod Identity examples
- Production-grade ACM certificates for Client VPN
- Restrict Client VPN access by groups
- More granular security group rules

---

## Current Status

This project has been tested successfully for:

```text
Terraform apply
EKS cluster creation
AWS Client VPN access
Private EKS endpoint access
kubectl get nodes
Terraform destroy readiness
```

Successful validation command:

```powershell
kubectl get nodes
```

Expected result:

```text
Worker nodes should show STATUS as Ready.
```

This confirms that the private EKS cluster is reachable through AWS Client VPN.