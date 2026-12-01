CLUSTER ?= k8s-baseline

.PHONY: cluster install-kyverno apply demo test scan clean

cluster:
	kind create cluster --name $(CLUSTER) --config kind-config.yaml

install-kyverno:
	./scripts/install-kyverno.sh

apply:
	kubectl apply -f policies/kyverno/
	kubectl apply -f manifests/

demo:
	-kubectl apply -f examples/bad-pod.yaml
	kubectl apply -f examples/good-deployment.yaml

# Offline policy tests (no cluster needed)
test:
	kyverno apply policies/kyverno --resource examples/good-deployment.yaml
	@if kyverno apply policies/kyverno --resource examples/bad-pod.yaml >/dev/null 2>&1; then \
	  echo "FAIL: bad-pod was accepted"; exit 1; \
	else echo "OK: bad-pod rejected"; fi

scan:
	./scripts/scan.sh

clean:
	kind delete cluster --name $(CLUSTER)
