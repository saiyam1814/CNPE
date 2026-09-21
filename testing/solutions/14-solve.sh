#!/bin/bash
set -euo pipefail
cat <<'EOF' | kubectl apply -f -
apiVersion: apiextensions.crossplane.io/v1
kind: Composition
metadata:
  name: xwebapp-kubernetes
spec:
  compositeTypeRef:
    apiVersion: platform.acme.dev/v1alpha1
    kind: XWebApp
  mode: Pipeline
  pipeline:
  - step: patch-and-transform
    functionRef:
      name: function-patch-and-transform
    input:
      apiVersion: pt.fn.crossplane.io/v1beta1
      kind: Resources
      resources:
      - name: app-deployment
        base:
          apiVersion: apps/v1
          kind: Deployment
          metadata:
            name: placeholder
          spec:
            replicas: 1
            selector:
              matchLabels:
                app: placeholder
            template:
              metadata:
                labels:
                  app: placeholder
              spec:
                containers:
                - name: web
                  image: placeholder
                  ports:
                  - containerPort: 80
        patches:
        - type: FromCompositeFieldPath
          fromFieldPath: metadata.namespace
          toFieldPath: metadata.namespace
          policy:
            fromFieldPath: Required
        - type: FromCompositeFieldPath
          fromFieldPath: spec.appName
          toFieldPath: metadata.name
          policy:
            fromFieldPath: Required
        - type: FromCompositeFieldPath
          fromFieldPath: spec.appName
          toFieldPath: spec.template.metadata.labels.app
          policy:
            fromFieldPath: Required
        - type: FromCompositeFieldPath
          fromFieldPath: spec.appName
          toFieldPath: spec.selector.matchLabels.app
          policy:
            fromFieldPath: Required
        - type: FromCompositeFieldPath
          fromFieldPath: spec.desiredReplicas
          toFieldPath: spec.replicas
          policy:
            fromFieldPath: Required
        - type: FromCompositeFieldPath
          fromFieldPath: spec.containerImage
          toFieldPath: spec.template.spec.containers[0].image
          policy:
            fromFieldPath: Required
        readinessChecks:
        - type: MatchCondition
          matchCondition:
            type: Available
            status: 'True'
      - name: app-service
        base:
          apiVersion: v1
          kind: Service
          metadata:
            name: placeholder
          spec:
            selector:
              app: placeholder
            ports:
            - port: 80
              targetPort: 80
        patches:
        - type: FromCompositeFieldPath
          fromFieldPath: metadata.namespace
          toFieldPath: metadata.namespace
          policy:
            fromFieldPath: Required
        - type: FromCompositeFieldPath
          fromFieldPath: spec.appName
          toFieldPath: metadata.name
          policy:
            fromFieldPath: Required
        - type: FromCompositeFieldPath
          fromFieldPath: spec.appName
          toFieldPath: spec.selector.app
          policy:
            fromFieldPath: Required
        readinessChecks:
        - type: None
EOF
cat <<'EOF' | kubectl apply -f -
apiVersion: platform.acme.dev/v1alpha1
kind: XWebApp
metadata:
  name: demo-site
  namespace: compose-sandbox
spec:
  crossplane:
    compositionRef:
      name: xwebapp-kubernetes
  appName: demo-site
  desiredReplicas: 2
  containerImage: nginx:1.25
EOF
kubectl -n compose-sandbox wait xwebapp/demo-site --for=condition=Ready --timeout=240s
kubectl -n compose-sandbox rollout status deploy/demo-site --timeout=180s
kubectl -n compose-sandbox get xwebapp,deploy,svc
