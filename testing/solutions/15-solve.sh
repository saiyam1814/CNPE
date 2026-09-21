#!/bin/bash
set -euo pipefail
cat <<'EOF' | kubectl apply -f -
apiVersion: apiextensions.crossplane.io/v2
kind: CompositeResourceDefinition
metadata:
  name: bucketapps.platform.example.io
spec:
  scope: Namespaced
  group: platform.example.io
  names:
    kind: BucketApp
    plural: bucketapps
  versions:
  - name: v1alpha1
    served: true
    referenceable: true
    schema:
      openAPIV3Schema:
        type: object
        required:
        - spec
        properties:
          spec:
            type: object
            required:
            - region
            - size
            properties:
              region:
                type: string
              size:
                type: string
EOF
kubectl wait xrd/bucketapps.platform.example.io --for=condition=Established --timeout=120s
cat <<'EOF' | kubectl apply -f -
apiVersion: apiextensions.crossplane.io/v1
kind: Composition
metadata:
  name: bucketapp-configmap
spec:
  compositeTypeRef:
    apiVersion: platform.example.io/v1alpha1
    kind: BucketApp
  mode: Pipeline
  pipeline:
  - step: patch-and-transform
    functionRef:
      name: function-patch-and-transform
    input:
      apiVersion: pt.fn.crossplane.io/v1beta1
      kind: Resources
      resources:
      - name: bucket-record
        base:
          apiVersion: v1
          kind: ConfigMap
          metadata:
            labels:
              platform.example.io/kind: bucket
          data:
            region: placeholder
            size: placeholder
        patches:
        - type: FromCompositeFieldPath
          fromFieldPath: metadata.name
          toFieldPath: metadata.name
          policy:
            fromFieldPath: Required
        - type: FromCompositeFieldPath
          fromFieldPath: metadata.namespace
          toFieldPath: metadata.namespace
          policy:
            fromFieldPath: Required
        - type: FromCompositeFieldPath
          fromFieldPath: spec.region
          toFieldPath: data.region
          policy:
            fromFieldPath: Required
        - type: FromCompositeFieldPath
          fromFieldPath: spec.size
          toFieldPath: data.size
          policy:
            fromFieldPath: Required
        readinessChecks:
        - type: None
EOF
cat <<'EOF' | kubectl apply -f -
apiVersion: platform.example.io/v1alpha1
kind: BucketApp
metadata:
  name: media-assets
  namespace: team-apps
spec:
  crossplane:
    compositionRef:
      name: bucketapp-configmap
  region: eu-west-1
  size: small
EOF
kubectl -n team-apps wait bucketapp/media-assets --for=condition=Ready --timeout=240s
kubectl -n team-apps get bucketapp,configmap
