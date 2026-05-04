# agent-platform-cicd

![CI](https://img.shields.io/github/actions/workflow/status/joshphillis/agent-platform-cicd/reusable-build-push.yml?label=CI)
![GHCR](https://img.shields.io/badge/Registry-GHCR-blue)
![Terraform](https://img.shields.io/badge/Terraform-Cloud%20Infra-5C4EE5)
![Kubernetes](https://img.shields.io/badge/Kubernetes-EKS%20%7C%20AKS-326CE5)

Centralized CI/CD pipeline for the AI agent platform ecosystem. Uses reusable GitHub Actions workflows to build, test, and deploy all platform services to EKS and AKS with staging → production promotion.

---

## Why This Exists

Each repo in the AI agent platform ecosystem originally had its own CI/CD pipeline — duplicated YAML, inconsistent deployment logic, and drift between AWS and Azure environments.

This repository solves that by providing:

- **One unified CI/CD engine** for all agent platform services  
- **Reusable workflows** for build, test, deploy  
- **Consistent promotion flow** from staging → production  
- **Cloud‑agnostic deployment** (EKS + AKS)  
- **Terraform‑driven infrastructure updates**  
- **GHCR‑based image versioning**  

This ensures every service — MCP server, RAG pipeline, agent platforms — deploys the same way, with the same quality gates, using the same infrastructure patterns.

---

## Architecture

### Full Ecosystem CI/CD Map (Mermaid)

```mermaid
flowchart TB

    %% -------------------------
    %% Source Repositories
    %% -------------------------
    subgraph Repos["AI Agent Platform Repositories"]
        MCP["aws-azure-mcp-infra-server"]
        RAG["aws-azure-rag-pipeline"]
        BEDROCK["aws-bedrock-eks-agent-platform"]
        AKS["azure-openai-aks-agent-platform"]
    end

    %% -------------------------
    %% CI/CD Engine
    %% -------------------------
    subgraph CICD["agent-platform-cicd (Central CI/CD Engine)"]
        BUILD["Reusable Build + Test + Push<br/>reusable-build-push.yml"]
        DEPLOY_EKS["Deploy to EKS<br/>reusable-deploy-eks.yml"]
        DEPLOY_AKS["Deploy to AKS<br/>reusable-deploy-aks.yml"]
    end

    %% -------------------------
    %% Cloud Targets
    %% -------------------------
    subgraph AWS["AWS Cloud"]
        EKS_STAGING["EKS Staging"]
        EKS_PROD["EKS Production"]
    end

    subgraph AZURE["Azure Cloud"]
        AKS_STAGING["AKS Staging"]
        AKS_PROD["AKS Production"]
    end

    %% -------------------------
    %% Flow: Repos → CI/CD
    %% -------------------------
    MCP -->|push to main| BUILD
    RAG -->|push to main| BUILD
    BEDROCK -->|push to main| BUILD
    AKS -->|push to main| BUILD

    %% -------------------------
    %% Flow: Build → Deploy Staging
    %% -------------------------
    BUILD -->|image digest| DEPLOY_EKS
    BUILD -->|image digest| DEPLOY_AKS

    DEPLOY_EKS --> EKS_STAGING
    DEPLOY_AKS --> AKS_STAGING

    %% -------------------------
    %% Release Promotion
    %% -------------------------
    MCP -->|git tag v*| BUILD
    RAG -->|git tag v*| BUILD
    BEDROCK -->|git tag v*| BUILD
    AKS -->|git tag v*| BUILD

    BUILD -->|release deploy| DEPLOY_EKS
    BUILD -->|release deploy| DEPLOY_AKS

    DEPLOY_EKS --> EKS_PROD
    DEPLOY_AKS --> AKS_PROD
```

---

## Workflows

### Reusable (called by others)

| Workflow | Purpose |
|---|---|
| `reusable-build-push.yml` | Build Docker image, run tests, push to GHCR |
| `reusable-deploy-eks.yml` | Terraform apply + kubectl rollout on EKS |
| `reusable-deploy-aks.yml` | Terraform apply + kubectl rollout on AKS |

### Callers (one per service)

| Workflow | Service | Cloud |
|---|---|---|
| `mcp-infra-server.yml` | aws-azure-mcp-infra-server | EKS |
| `rag-pipeline.yml` | aws-azure-rag-pipeline | EKS |
| `bedrock-eks-agent.yml` | aws-bedrock-eks-agent-platform | EKS |
| `azure-openai-aks-agent.yml` | azure-openai-aks-agent-platform | AKS |

---

## Deployment Flow

### Staging (automatic)
Triggered on every push to `main`:

```
push to main → build → test → push image → terraform apply (staging) → smoke test
```

### Production (manual promotion)
Triggered by publishing a GitHub Release:

```
git tag v1.2.3 → push tag → create release → build → deploy (production) → smoke test
```

---

## Terraform Backend Layout (Mermaid)

```mermaid
flowchart TB
    subgraph AWS["AWS (EKS Deployments)"]
        S3["S3 Bucket<br/>Terraform State"]
        DDB["DynamoDB Table<br/>State Locking"]
    end

    subgraph Azure["Azure (AKS Deployments)"]
        SA["Storage Account<br/>tfstate"]
        BC["Blob Container<br/>terraform/"]
    end

    GH["GitHub Actions Runner"] -->|reads/writes state| S3
    GH -->|reads/writes state| DDB
    GH -->|reads/writes state| SA
    GH -->|reads/writes state| BC
```

---

## Required Secrets

Add these in **GitHub → Settings → Secrets and variables → Actions**.

### AWS (EKS deployments)

| Secret | Description |
|---|---|
| `AWS_ACCESS_KEY_ID` | AWS access key |
| `AWS_SECRET_ACCESS_KEY` | AWS secret key |
| `TF_BACKEND_BUCKET` | S3 bucket for Terraform state |

### Azure (AKS deployments)

| Secret | Description |
|---|---|
| `AZURE_CLIENT_ID` | Service principal client ID |
| `AZURE_CLIENT_SECRET` | Service principal secret |
| `AZURE_TENANT_ID` | Azure tenant ID |
| `AZURE_SUBSCRIPTION_ID` | Azure subscription ID |
| `TF_BACKEND_STORAGE_ACCOUNT` | Storage account for Terraform state |
| `TF_BACKEND_CONTAINER` | Blob container for Terraform state |

---

## Running Workflows Locally with `act`

You can simulate GitHub Actions locally using [`act`](https://github.com/nektos/act).

### 1. Install act

```bash
brew install act
```

### 2. Run a workflow locally

```bash
act -W .github/workflows/mcp-infra-server.yml
```

### 3. Pass secrets via `.secrets` file

Create `.secrets`:

```
AWS_ACCESS_KEY_ID=xxxx
AWS_SECRET_ACCESS_KEY=xxxx
```

Then run:

```bash
act --secret-file .secrets
```

> Note: Terraform + Kubernetes steps will run in dry‑run mode unless you mount credentials and kubeconfigs.

---

## Adding a New Service

1. Copy an existing caller workflow (e.g. `mcp-infra-server.yml`)
2. Update:
   - `image_name`
   - `terraform_dir`
   - cluster names (EKS or AKS)
3. Commit — the pipeline runs automatically on next push

---

## Related Repositories

| Repo | Description |
|---|---|
| [aws-azure-mcp-infra-server](https://github.com/joshphillis/aws-azure-mcp-infra-server) | MCP server for live AWS/Azure infra + agent memory + RAG tools |
| [aws-azure-rag-pipeline](https://github.com/joshphillis/aws-azure-rag-pipeline) | RAG pipeline for infra docs and code |
| [aws-bedrock-eks-agent-platform](https://github.com/joshphillis/aws-bedrock-eks-agent-platform) | AI agent platform on AWS Bedrock + EKS |
| [azure-openai-aks-agent-platform](https://github.com/joshphillis/azure-openai-aks-agent-platform) | AI agent platform on Azure OpenAI + AKS |

---

## License

MIT
