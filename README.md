# agent-platform-cicd

Centralized CI/CD pipeline for the AI agent platform ecosystem. Uses reusable GitHub Actions workflows to build, test, and deploy all platform services to EKS and AKS with staging → production promotion.

---

## Architecture

```
                        push to main
                             │
                             ▼
                    ┌─────────────────┐
                    │  Reusable:      │
                    │  Build + Test   │
                    │  Push to GHCR   │
                    └────────┬────────┘
                             │ image digest
                             ▼
                    ┌─────────────────┐
                    │  Deploy:        │
                    │  Staging        │
                    │  (EKS or AKS)   │
                    └────────┬────────┘
                             │
                    git tag v*│ (release)
                             ▼
                    ┌─────────────────┐
                    │  Deploy:        │
                    │  Production     │
                    │  (EKS or AKS)   │
                    └─────────────────┘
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

### Staging
Triggered automatically on every push to `main`:
```
push to main → build → test → push image → terraform apply (staging) → smoke test
```

### Production
Triggered by publishing a GitHub Release (semver tag):
```
git tag v1.2.3 → push tag → create release → build → deploy (production) → smoke test
```

---

## Required Secrets

Add these in **GitHub → Settings → Secrets and variables → Actions**:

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

## Adding a New Service

1. Copy an existing caller workflow (e.g. `mcp-infra-server.yml`)
2. Update `image_name`, `terraform_dir`, and cluster names
3. Commit — the pipeline runs automatically on next push

---

## Related Repositories

| Repo | Description |
|---|---|
| [aws-azure-mcp-infra-server](https://github.com/joshphillis/aws-azure-mcp-infra-server) | MCP server for live AWS/Azure infra + agent memory |
| [aws-azure-rag-pipeline](https://github.com/joshphillis/aws-azure-rag-pipeline) | RAG pipeline for infra docs and code |
| [aws-bedrock-eks-agent-platform](https://github.com/joshphillis/aws-bedrock-eks-agent-platform) | AI agent platform on AWS Bedrock + EKS |
| [azure-openai-aks-agent-platform](https://github.com/joshphillis/azure-openai-aks-agent-platform) | AI agent platform on Azure OpenAI + AKS |

---

## License

MIT
