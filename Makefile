ENVS    := dev prod
K8S_VER := 1.30.0

.PHONY: help lint validate kind-up deploy kind-down

help: ## List targets
	@grep -E '^[a-z-]+:.*##' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-10s %s\n", $$1, $$2}'

lint: ## yamllint + helm lint
	yamllint -c .yamllint.yml .
	@for e in $(ENVS); do helm lint charts/webapp --strict -f environments/$$e/values.yaml; done

validate: lint ## Render everything and check it against the Kubernetes schemas
	@for e in $(ENVS); do \
	  helm template webapp charts/webapp -n webapp-$$e -f environments/$$e/values.yaml \
	    | kubeconform -strict -summary -kubernetes-version $(K8S_VER); \
	  kubectl kustomize platform/overlays/$$e \
	    | kubeconform -strict -summary -kubernetes-version $(K8S_VER); \
	done

kind-up: ## Create a local kind cluster
	kind create cluster --name gitops

deploy: ## Apply the dev platform baseline and install the chart
	kubectl apply -k platform/overlays/dev
	helm upgrade --install webapp charts/webapp -n webapp-dev -f environments/dev/values.yaml --wait

kind-down: ## Delete the local cluster
	kind delete cluster --name gitops
