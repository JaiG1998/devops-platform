# GitHub OIDC Authentication

This document describes the GitHub Actions OIDC (OpenID Connect) authentication setup used by this repository to access AWS resources without long-lived access keys.

## Overview

The repository uses two IAM roles assumed via GitHub OIDC:

1. **Plan Role** - For Terraform planning and infrastructure operations
2. **Push Role** - For ECR image pushes (main branch only)

Both roles use short-lived credentials and are scoped to specific conditions.

## Roles Table

| Role Name | Purpose | Trust Conditions | Permissions |
|-----------|---------|------------------|-------------|
| `GitHubActionsTerraformPlanRole` | Terraform planning, `terraform plan` and `apply` | • Audience: `sts.amazonaws.com`<br>• Subject: PRs or main branch refs<br>• Source repository: `JaiG1998/devops-platform` | • AdministratorAccess (read-only backend state access)<br>• Scoped to repository ARNs only |
| `GitHubActionsECRPushRole` | ECR image pushes (push events to main) | • Audience: `sts.amazonaws.com`<br>• Event: `push`<br>• Subject: `refs/heads/main` only<br>• Source repository: `JaiG1998/devops-platform` | • ECR GetAuthorizationToken<br>• ECR Layer Upload (BatchCheckLayerAvailability, UploadLayerPart, CompleteLayerUpload, InitiateLayerUpload)<br>• ECR Image Put (PutImage)<br>• **Deny** on `ecr:BatchDeleteImage` (prevents accidental image deletion)<br>• Scoped to repository ARNs only |

## Trust Policy Details

### Plan Role Trust Policy

- **Action**: `sts:AssumeRoleWithWebIdentity`
- **Principal**: GitHub OIDC provider (`token.actions.githubusercontent.com`)
- **Audience**: `sts.amazonaws.com`
- **Subject Conditions**:
  - `repo:JaiG1998/devops-platform:pull_request` - PR builds
  - `repo:JaiG1998/devops-platform:ref:refs/heads/main` - main branch pushes
  - `repo:JaiG1998@*/devops-platform@*:pull_request` - fork PRs
  - `repo:JaiG1998@*/devops-platform@*:ref:refs/heads/main` - fork main pushes

### Push Role Trust Policy

- **Action**: `sts:AssumeRoleWithWebIdentity`
- **Principal**: GitHub OIDC provider (`token.actions.githubusercontent.com`)
- **Audience**: `sts.amazonaws.com`
- **Event Condition**: `push` (only triggered on push events)
- **Subject Conditions**:
  - `repo:JaiG1998/devops-platform:ref:refs/heads/main` - main branch only
  - `repo:JaiG1998@*/devops-platform@*:ref:refs/heads/main` - fork main pushes are **denied**

## Setting Repository Variables

The role ARNs should be stored as **repository variables** (not secrets) in GitHub:

1. Go to Repository Settings → Secrets and variables → Actions
2. Add repository variable `AWS_ROLE_ARN` with the Plan Role ARN
3. Add repository variable `AWS_PUSH_ROLE_ARN` with the Push Role ARN (optional - only needed if using the push workflow)

These variables are referenced in the Terraform CI workflow via `${{ vars.AWS_ROLE_ARN }}`.

## Workflows That Use These Roles

- **Terraform CI** (`.github/workflows/terraform-ci.yml`): Uses `AWS_ROLE_ARN` for all PR and main branch Terraform operations
- **Test Push Role** (`.github/workflows/test-push-role.yml`): Runs only on main, assumes `AWS_PUSH_ROLE_ARN`, and prints `aws sts get-caller-identity`
- **K8s CI** (`.github/workflows/k8s-ci.yml`): Uses OIDC for Kubernetes deployments

## Deny Tests (Verification)

The following access control tests should pass:

| Test | Expected Result |
|------|----------------|
| Pull request branch assumes the role | ❌ **Denied** - PRs use the plan role, not the push role |
| Another repository assumes the role | ❌ **Denied** - Trust policy is scoped to `JaiG1998/devops-platform` |
| Push to a repository not on the list is denied | ❌ **Denied** - Trust policy checks specific repo subject |
| Deleting an image is denied | ✅ **Denied** - Policy has `Deny` on `ecr:BatchDeleteImage` with condition `ecr:DeleteTag = true` |

## Migration Guide

If you need to add the push role to a new repository:

1. Update the `github_org` and `github_repo` variables in `terraform/modules/ci-access/`
2. Add the repository ARN to the trust policy subject conditions
3. Set the `AWS_ROLE_ARN` and `AWS_PUSH_ROLE_ARN` repository variables
4. Update the workflows to use the appropriate role ARN