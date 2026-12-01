#!/usr/bin/env bash
set -euo pipefail
echo "== Trivy: misconfiguration scan =="
trivy config --severity HIGH,CRITICAL manifests/ examples/good-deployment.yaml

echo "== kube-bench (indicative on kind) =="
kubectl apply -f https://raw.githubusercontent.com/aquasecurity/kube-bench/main/job.yaml
kubectl wait --for=condition=complete job/kube-bench --timeout=120s
kubectl logs job/kube-bench | tail -n 60
kubectl delete job kube-bench
