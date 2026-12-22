<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/header-dark.svg">
  <img src="docs/assets/header.svg" alt="k8s-gitops-platform" width="100%">
</picture>

[![ci](https://github.com/pavantrivedi/k8s-gitops-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/pavantrivedi/k8s-gitops-platform/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/pavantrivedi/k8s-gitops-platform)](https://github.com/pavantrivedi/k8s-gitops-platform/releases)
![license](https://img.shields.io/badge/license-MIT-blue)

A small, opinionated **GitOps reference platform** for Kubernetes: a hardened Helm chart, per-environment
values, a namespace baseline (quota, limits, default-deny networking, Pod Security), and Argo CD
app-of-apps manifests that wire it together. Git is the only way anything reaches the cluster.

Every pull request is rendered, schema-checked, and **deployed to a throwaway kind cluster** with the
`restricted` Pod Security Standard enforced, so a change that would be rejected in a real cluster fails CI first.

## How it fits together

```mermaid
flowchart LR
    dev([Engineer]) -->|pull request| gh[GitHub]
    gh --> ci{{CI: lint, helm template,<br/>kubeconform, kind deploy}}
    ci -->|merge to main| repo[(main branch)]
    repo -->|release| tag[(release tag)]
    repo -->|dev tracks main| argo[Argo CD]
    tag -->|prod tracks a tag| argo
    argo -->|auto-sync| devns[webapp-dev]
    argo -->|manual sync after review| prodns[webapp-prod]
    subgraph cluster[Kubernetes cluster]
        devns
        prodns
    end
```

| Path | What it holds |
| --- | --- |
| `charts/webapp` | Helm chart for a stateless HTTP service. Defaults are the secure choice. |
| `environments/{dev,prod}` | The only per-environment differences: replicas, resources, autoscaling, ingress. |
| `platform/` | Kustomize baseline applied to every app namespace, with `dev` and `prod` overlays. |
| `argocd/` | Two `AppProject`s, the `root` app-of-apps, and one `Application` per component and environment. |
| `tests/` | The client pod CI uses to traffic-test the NetworkPolicies. |

## Design decisions

- **Secure by default.** The chart runs as a non-root user with a read-only root filesystem, no privilege
  escalation, all capabilities dropped, a `RuntimeDefault` seccomp profile and no service account token.
  That is the `restricted` Pod Security Standard, and the namespaces enforce it.
- **Zero-trust networking.** Each namespace starts with a default-deny policy plus a DNS exception. The chart
  adds a single ingress rule for its own port, from its own namespace and a short allow-list.
- **Availability.** Rolling updates with `maxUnavailable: 0`, a PodDisruptionBudget, topology spread across
  nodes and zones, and an HPA in prod.
- **Controlled promotion.** `dev` auto-syncs from `main`. `prod` follows a release tag and has no automated
  sync: a change reaches it as a release tag plus a reviewed pull request that moves `targetRevision` in
  `argocd/apps/*-prod.yaml`, then a person reviews the diff in Argo CD and syncs. The `root` app-of-apps owns
  the prod `Application` objects, so it is synced by hand too; auto-pruning it could delete a prod
  `Application` and, through its finalizer, the workloads.
- **Blast-radius limits.** Both `AppProject`s accept only this repository. `platform`, which every workload
  `Application` uses, deploys only to `webapp-dev` and `webapp-prod`, with `Namespace` as its one
  cluster-scoped kind. `bootstrap`, used only by `root`, may create nothing but `Application` objects in
  `argocd`, so no workload manifest can write into Argo CD's own namespace. Quotas and a limit range stop a
  runaway workload from starving the cluster.

## Try it locally

Needs Docker, `kind`, `kubectl` and `helm`.

```bash
make kind-up      # local cluster
make deploy       # platform baseline + chart with the dev values
kubectl -n webapp-dev port-forward svc/webapp 8080:80
curl localhost:8080/healthz
make kind-down
```

`make validate` renders both environments and checks them against the Kubernetes schemas
(needs `kubeconform` and `yamllint` too).

To use it with Argo CD, install Argo CD, then `kubectl apply -f argocd/appproject.yaml -f argocd/root.yaml`
and sync `root`. It has no automated sync, so sync it again whenever `argocd/apps` changes. Change `repoURL`
in `argocd/` if you fork this.

## What is and is not verified

- **Verified in CI on every push:** yamllint, `helm lint --strict`, schema validation of the rendered chart,
  the Kustomize overlays and the Argo CD resources, and a real install on a kind cluster with Pod Security
  enforced. kindnet, kind's default CNI, enforces NetworkPolicy (since kind v0.24.0; CI pins v0.33.0), so CI
  also sends real traffic: a client in an allowed namespace must reach the service and a client in any other
  namespace must be blocked. Both clients run under the `restricted` Pod Security Standard.
- **Not exercised here:** a live Argo CD instance, a cloud cluster, or real ingress and TLS. The `cert-manager`
  annotation and hostnames in `environments/prod` are placeholders. Only the chart's ingress rule is
  traffic-tested; the namespace egress rules (default deny plus DNS) are schema-checked.
- **Image tags** are pinned by tag, not digest. In a real setup I would pin a digest and let Renovate open the
  bump pull requests.

## Roadmap

- Pin image digests and add Renovate
- Sign images with cosign and verify them with an admission policy
- Add a Kyverno or Gatekeeper policy set
- Add Argo Rollouts for canary releases

## Contributing

Issues and pull requests are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) lists the checks to run
locally, [SECURITY.md](SECURITY.md) explains how to report a vulnerability privately, and
[CHANGELOG.md](CHANGELOG.md) records what changed in each release.

## License

MIT
