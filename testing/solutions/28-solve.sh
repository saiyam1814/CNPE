#!/bin/bash
set -euo pipefail
cat <<'EOF' | kubectl apply -f -
apiVersion: source.toolkit.fluxcd.io/v1
kind: GitRepository
metadata:
  name: podinfo
  namespace: flux-system
spec:
  interval: 1m
  url: https://github.com/stefanprodan/podinfo
  ref: { branch: master }
---
apiVersion: helm.toolkit.fluxcd.io/v2
kind: HelmRelease
metadata:
  name: podinfo-ui
  namespace: flux-system
spec:
  interval: 1m
  targetNamespace: apps-ui
  releaseName: podinfo-ui
  driftDetection:
    mode: enabled
  chart:
    spec:
      chart: charts/podinfo
      reconcileStrategy: Revision
      sourceRef: { kind: GitRepository, name: podinfo }
  values:
    replicaCount: 2
    service: { type: ClusterIP }
    ui: { color: "#336699" }
  install: { createNamespace: true }
EOF
kubectl -n flux-system wait gitrepository/podinfo --for=condition=Ready --timeout=300s
kubectl -n flux-system wait helmrelease/podinfo-ui --for=condition=Ready --timeout=300s
flux reconcile helmrelease podinfo-ui -n flux-system --with-source
kubectl -n flux-system wait helmrelease/podinfo-ui --for=condition=Ready --timeout=300s
kubectl -n apps-ui rollout status deploy/podinfo-ui --timeout=300s
flux get all -n flux-system
