# Kubernetes Manifests

This folder is intentionally separated from Terraform infrastructure.

Suggested structure:

```text
kubernetes/
├── namespaces/     # namespace YAMLs
├── apps/           # app deployments/services/configmaps/secrets references
├── ingress/        # ingress, gateway, load balancer resources
└── base/           # common kustomize base resources
```

Deploy manually for now:

```bash
kubectl apply -f kubernetes/namespaces/
kubectl apply -f kubernetes/apps/
kubectl apply -f kubernetes/ingress/
```

Later improvement: add Argo CD or Flux and keep this folder as GitOps source of truth.
