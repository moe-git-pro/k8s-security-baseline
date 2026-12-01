# k8s-security-baseline

A small, runnable Kubernetes security baseline you can test on a laptop with `kind`.
It combines **admission policies (Kyverno)**, **Pod Security Admission**, **default-deny
NetworkPolicies**, **least-privilege RBAC**, and **automated scanning (Trivy, kube-bench)**,
all checked in CI on every push.

> Generic reference project. Not derived from any employer's code.

## Architecture

```mermaid
flowchart LR
    Dev[Developer / CI] -->|kubectl apply| API[API Server]
    API --> PSA[Pod Security Admission<br/>restricted]
    API --> KYV[Kyverno admission policies]
    PSA --> NS[(secure-app namespace)]
    KYV --> NS
    NS --> NP[Default-deny NetworkPolicy]
    NS --> RBAC[Least-privilege RBAC<br/>no SA token automount]
    CI[GitHub Actions] -->|kyverno apply + Trivy| Dev
    Scan[kube-bench + Trivy scan] --> NS
```

## What is enforced

| Control | Where | Maps to |
|---|---|---|
| No privileged containers | `policies/kyverno/disallow-privileged.yaml` | CIS 5.2.1, Pod Security `restricted` |
| Run as non-root | `policies/kyverno/require-non-root.yaml` | CIS 5.2.6 |
| No privilege escalation, drop ALL capabilities | `policies/kyverno/restrict-capabilities.yaml` | CIS 5.2.5, 5.2.9 |
| CPU/memory limits required | `policies/kyverno/require-resource-limits.yaml` | Resource-exhaustion defence |
| Pinned image tags (no `:latest`) | `policies/kyverno/disallow-latest-tag.yaml` | Supply-chain hygiene |
| Trusted registries only | `policies/kyverno/restrict-registries.yaml` | Supply-chain hygiene |
| Namespace-level Pod Security `restricted` | `manifests/00-namespace.yaml` | Pod Security Standards |
| Default-deny + explicit allows | `manifests/10-networkpolicies.yaml` | CIS 5.3.2 |
| Least-privilege RBAC, no token automount | `manifests/20-rbac.yaml` | CIS 5.1.x |

## Quick start

Requirements: Docker, `kind`, `kubectl`, `helm`, and the [Kyverno CLI](https://kyverno.io/docs/kyverno-cli/).

```bash
make cluster          # create a kind cluster
make install-kyverno  # install Kyverno with Helm
make apply            # apply policies + baseline manifests
make demo             # good workload admitted, bad pod rejected
make scan             # Trivy config scan + kube-bench
```

Run the policy checks **without a cluster** (this is what CI does):

```bash
make test
```

## Demo

```text
$ kubectl apply -f examples/bad-pod.yaml
Error from server: admission webhook denied the request:
  disallow-privileged-containers: Privileged containers are not allowed.

$ kubectl apply -f examples/good-deployment.yaml
deployment.apps/web created
```

(Replace this block with a real terminal screenshot or asciinema recording from your own run.)

## Repository layout

```
policies/kyverno/   Admission policies (Enforce mode)
manifests/          Namespace (PSA), NetworkPolicies, RBAC
examples/           One compliant workload, one deliberately bad pod
scripts/            Install and scan helpers
.github/workflows/  CI: policy tests + Trivy
```

## Notes and limits

- `kube-bench` on `kind` gives indicative results only; managed clusters (EKS, AKS, GKE)
  have their own benchmark variants.
- NetworkPolicies need a CNI that enforces them. Recent `kindnet` does; if yours does not, use Calico.
- On real clusters, start policies in `Audit` mode, review the reports, then switch to `Enforce`.
- Edit `restrict-registries.yaml` to match your own trusted registries.

## Design choices

- Policies are small and single-purpose so failures are easy to explain.
- The same checks run locally and in CI.
- Defence in depth: PSA (built-in) + Kyverno (custom) + NetworkPolicy + RBAC.

## Roadmap

- [ ] `kyverno test` suites with expected results
- [ ] Image signature verification with Cosign
- [ ] Falco runtime detection rules
- [ ] Policy reports exported to Prometheus/Grafana

## License

MIT
