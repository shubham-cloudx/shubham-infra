# Multi-Account Terraform Infrastructure

A comprehensive Terraform workspace for managing AWS infrastructure across multiple accounts and regions with automated CI/CD pipelines using AWS CodePipeline, CodeBuild, and CodeCommit.

## 🏗️ Architecture Overview

This project implements a multi-account AWS infrastructure deployment strategy with the following key components:

- **Multi-Account Setup**: DEV, QA, STAGING, and PROD environments in separate AWS accounts
- **Cross-Account Roles**: Secure cross-account access using IAM roles with external IDs
- **Automated CI/CD Pipeline**: CodePipeline with validation, planning, and deployment stages
- **Infrastructure as Code**: Modular Terraform code with reusable modules
- **Security & Compliance**: CloudTrail, KMS encryption, security scanning, and best practices
- **Monitoring & Alerting**: CloudWatch, EventBridge, and SNS integrations

### Architecture Diagram

```
┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐    ┌─────────────────┐
│   CICD Account  │    │   DEV Account   │    │   QA Account    │    │  PROD Account   │
│                 │    │                 │    │                 │    │                 │
│  ┌─────────────┐│    │  ┌─────────────┐│    │  ┌─────────────┐│    │  ┌─────────────┐│
│  │CodeCommit   ││    │  │    VPC      ││    │  │    VPC      ││    │  │    VPC      ││
│  │Repository   ││    │  │   Subnets   ││    │  │   Subnets   ││    │  │   Subnets   ││
│  └─────────────┘│    │  │     ALB     ││    │  │     ALB     ││    │  │     ALB     ││
│  ┌─────────────┐│    │  │   Security  ││    │  │   Security  ││    │  │   Security  ││
│  │CodePipeline ││───▶│  │   Groups    ││    │  │   Groups    ││    │  │   Groups    ││
│  │   Stages    ││    │  │  CloudTrail ││    │  │  CloudTrail ││    │  │  CloudTrail ││
│  └─────────────┘│    │  │ CloudWatch  ││    │  │ CloudWatch  ││    │  │ CloudWatch  ││
│  ┌─────────────┐│    │  │     KMS     ││    │  │     KMS     ││    │  │     KMS     ││
│  │  CodeBuild  ││    │  └─────────────┘│    │  └─────────────┘│    │  └─────────────┘│
│  │  Projects   ││    │                 │    │                 │    │                 │
│  └─────────────┘│    │ Cross-Account   │    │ Cross-Account   │    │ Cross-Account   │
│                 │    │     Role        │    │     Role        │    │     Role        │
└─────────────────┘    └─────────────────┘    └─────────────────┘    └─────────────────┘
```

## 📁 Project Structure

```
terraform-multiaccount-infra/
├── modules/                    # Reusable Terraform modules
│   ├── vpc/                   # VPC with subnets, NAT, IGW
│   ├── alb/                   # Application Load Balancer
│   ├── iam/                   # IAM roles and policies
│   ├── kms/                   # KMS encryption keys
│   ├── cloudtrail/            # CloudTrail logging
│   ├── cloudwatch/            # CloudWatch monitoring
│   ├── eventbridge/           # EventBridge rules
│   ├── codecommit/            # CodeCommit repository
│   ├── codebuild/             # CodeBuild projects
│   └── codepipeline/          # CodePipeline configuration
├── environments/              # Environment-specific configurations
│   ├── dev/                   # Development environment
│   ├── qa/                    # QA environment
│   ├── staging/               # Staging environment
│   └── prod/                  # Production environment
├── pipelines/                 # CI/CD pipeline infrastructure
├── policies/                  # IAM policies and documents
├── buildspec-validate.yml     # Validation build specification
├── buildspec-plan.yml         # Planning build specification
├── buildspec-apply.yml        # Deployment build specification
├── .tflint.hcl               # TFLint configuration
├── backend.tf                # Terraform backend configuration
└── README.md                 # This file
```

## 🚀 Getting Started

### Prerequisites

1. **AWS CLI**: Configure with appropriate credentials
2. **Terraform**: Version >= 1.0
3. **Multiple AWS Accounts**: DEV, QA, STAGING, PROD, and CICD accounts
4. **Permissions**: Admin access to all accounts initially

### Account Setup

1. **CICD Account**: Where the pipeline runs
2. **Target Accounts**: DEV, QA, STAGING, PROD where infrastructure is deployed

### Step 1: Configure Backend

Create S3 buckets and DynamoDB tables for Terraform state in each target account:

```bash
# For each environment (dev, qa, staging, prod)
aws s3 mb s3://terraform-state-{env}-multiaccount-infra --region us-west-2
aws dynamodb create-table \
  --table-name terraform-locks-{env} \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5 \
  --region us-west-2
```

### Step 2: Deploy Cross-Account Roles

First, deploy the cross-account IAM roles in each target account. Create a temporary `cross-account-role.tf` in each target account:

```hcl
resource "aws_iam_role" "cross_account_deployment" {
  name = "CrossAccountDeploymentRole"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::CICD-ACCOUNT-ID:root"
        }
        Condition = {
          StringEquals = {
            "sts:ExternalId" = "your-external-id-here"
          }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "admin_policy" {
  role       = aws_iam_role.cross_account_deployment.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}
```

### Step 3: Deploy Pipeline Infrastructure

In the CICD account, deploy the pipeline:

```bash
cd pipelines/
terraform init
terraform plan
terraform apply
```

### Step 4: Configure Environment Variables

Update the `terraform.tfvars` files in each environment directory with your specific values:

```hcl
# environments/dev/terraform.tfvars
aws_region      = "us-west-2"
assume_role_arn = "arn:aws:iam::DEV-ACCOUNT-ID:role/CrossAccountDeploymentRole"
vpc_cidr        = "10.0.0.0/16"
# ... other variables
```

### Step 5: Push Code to Repository

The pipeline will automatically trigger on code pushes to the main branch.

## 🔧 Module Documentation

### VPC Module

Creates a VPC with public and private subnets across multiple availability zones.

**Features:**
- Multi-AZ deployment
- NAT Gateways for private subnets
- VPC Flow Logs
- Database subnets (optional)
- Route tables and security groups

### ALB Module

Deploys an Application Load Balancer with SSL/TLS termination.

**Features:**
- Internet-facing or internal ALB
- HTTP to HTTPS redirection
- Target groups with health checks
- SSL certificate integration
- Access logs to S3

### IAM Module

Manages cross-account IAM roles and policies.

**Features:**
- Cross-account deployment roles
- CodePipeline service roles
- CodeBuild service roles
- EventBridge roles
- Least-privilege principle

### KMS Module

Provides encryption keys for various AWS services.

**Features:**
- Service-specific keys
- Cross-account access
- Key rotation
- Policy management

### CloudTrail Module

Implements comprehensive API logging.

**Features:**
- Multi-region trails
- S3 log storage with lifecycle
- CloudWatch integration
- Event filtering
- Encryption with KMS

## 🔄 CI/CD Pipeline

The pipeline consists of the following stages:

### 1. Source
- Monitors CodeCommit repository for changes
- Triggers on commits to main branch

### 2. Validation
- **Terraform Format**: Ensures consistent formatting
- **Terraform Validate**: Syntax and logic validation
- **TFLint**: Advanced linting and best practices
- **Checkov**: Security and compliance scanning
- **Terrascan**: Additional security analysis

### 3. Planning (Per Environment)
- Generates Terraform execution plans
- Assumes cross-account roles
- Saves plans as artifacts

### 4. Manual Approval
- Human approval gates for QA, Staging, and Production
- SNS notifications to approvers

### 5. Deployment (Per Environment)
- Applies Terraform plans
- Captures outputs and state information

### Pipeline Flow

```
Source → Validate → Plan-Dev → Deploy-Dev → Plan-QA → Approve-QA → Deploy-QA
                                                                      ↓
Deploy-Prod ← Approve-Prod ← Plan-Prod ← Deploy-Staging ← Approve-Staging ← Plan-Staging
```

## 🛡️ Security Best Practices

### 1. Cross-Account Access
- Uses IAM roles instead of access keys
- External IDs for additional security
- Least-privilege policies

### 2. Encryption
- KMS encryption for all data at rest
- Separate keys per environment and service
- Key rotation enabled

### 3. Network Security
- Private subnets for application workloads
- Security groups with specific rules
- VPC Flow Logs enabled

### 4. Audit & Compliance
- CloudTrail in all accounts
- Centralized logging
- Compliance scanning with Checkov

### 5. Infrastructure Scanning
- Multiple security tools in pipeline
- Fail fast on security violations
- Continuous compliance monitoring

## 📊 Monitoring & Alerting

### CloudWatch Integration
- Custom dashboards per environment
- Metric alarms for key resources
- Log aggregation and retention

### SNS Notifications
- Pipeline approval notifications
- Alert notifications
- Incident management integration

### EventBridge Rules
- Automated pipeline triggers
- Cross-account event routing
- Integration with monitoring tools

## 🔧 Customization

### Adding New Environments

1. Create new directory in `environments/`
2. Copy configuration from existing environment
3. Update account IDs and settings
4. Add to pipeline configuration
5. Deploy cross-account role in new account

### Adding New Modules

1. Create module directory in `modules/`
2. Follow standard module structure:
   - `main.tf`
   - `variables.tf`
   - `outputs.tf`
   - `README.md`
3. Include in environment configurations
4. Update documentation

### Customizing Pipeline

1. Modify `pipelines/main.tf`
2. Add new CodeBuild projects
3. Update buildspec files
4. Configure additional approval gates

## 🚨 Troubleshooting

### Common Issues

1. **Cross-Account Role Issues**
   - Verify role ARNs in variables
   - Check external ID configuration
   - Validate trust policy

2. **Backend State Issues**
   - Ensure S3 buckets exist
   - Verify DynamoDB tables
   - Check permissions

3. **Pipeline Failures**
   - Review CodeBuild logs
   - Check Terraform plan output
   - Validate resource limits

### Debugging Steps

1. Check CloudWatch Logs for build details
2. Review Terraform state files
3. Validate cross-account permissions
4. Test role assumption manually

## 📝 Contributing

1. Fork the repository
2. Create feature branch
3. Follow Terraform best practices
4. Add tests and documentation
5. Submit pull request

### Code Standards

- Use consistent naming conventions
- Follow Terraform style guide
- Include variable descriptions
- Add output descriptions
- Write comprehensive documentation

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🤝 Support

For questions and support:
- Create an issue in the repository
- Contact the platform team
- Review Terraform documentation

## 🔗 Useful Links

- [Terraform Documentation](https://www.terraform.io/docs)
- [AWS Provider Documentation](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Terraform Best Practices](https://www.terraform-best-practices.com/)
- [AWS Well-Architected Framework](https://aws.amazon.com/architecture/well-architected/)

---

**Built with ❤️ by the Platform Engineering Team**