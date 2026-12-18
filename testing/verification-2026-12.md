# Local verification on Kubernetes 1.37: December 2026

On 18 December 2026 all 28 scenarios were run again on kind with Kubernetes v1.37.0,
the version the [official CNPE instructions](https://docs.linuxfoundation.org/tc-docs/certification/important-instructions-cnpe)
listed for the exam environment that day. Every scenario passed its setup, worked
solution and all verifiers. Five of them passed only after a change that is part of
this revision: three Istio scenarios needed a new image registry, and two reference
solutions had timing races.

These are local kind results. The hosted Killercoda and KodeKloud environments were
not part of these runs.

## Environment

- kind v0.32.0 with node image `kindest/node:v1.37.0`, kubectl v1.36.3, macOS arm64 host.
- Three disposable clusters with separate kubeconfigs, working directories and Helm
  configuration. One used Calico v3.32.1; two used kind's default CNI.
- Tool versions as pinned in each scenario's setup script.

## Results

| Scenarios | Result on Kubernetes v1.37.0 |
|---|---|
| 01 02 03 04 06 13 14 15 17 18 20 21 22 23 | Passed unchanged (Calico cluster) |
| 08 09 10 11 12 19 25 27 28 | Passed unchanged (default CNI) |
| 07 24 26 | Passed after the Istio registry change below |
| 05 16 | Passed after the reference-solution fixes below |

## What failed first, and why

- **Istio scenarios 07, 24 and 26.** Istio 1.30 pulls its images from
  `registry.istio.io/release` by default. The Istio project
  [retired that registry on 16 December 2026](https://istio.io/latest/blog/2026/retirement-of-gcp/),
  so `istiod` stayed in `ImagePullBackOff` (`403 Forbidden` from the registry's token
  endpoint) and the labs never became ready. The three setup scripts now pass
  `--set hub=docker.io/istio` to `istioctl install`. This affects every environment
  that installs Istio 1.30 when a lab starts, not only kind.
- **Scenarios 05 and 19 after 02 on one cluster.** Scenario 02 redefines the
  StorageClass `standard`. On kind that removes the class's default marker, so the
  claims that scenarios 05 and 19 create without a class stayed `Pending`. Both passed
  on a cluster where 02 had not run. `./lab.sh start` now restores the default marker
  before it builds a lab.
- **Scenario 16 reference solution.** The script opened its port-forward before
  Grafana's HTTP server was listening; kubectl dropped the forward and every retry
  failed. The script now restarts the forward until `/api/health` answers.
- **Scenario 05 reference solution.** The script continued as soon as a namespace
  appeared in OpenCost's allocation data, which can happen before its first non-zero
  cost. It now waits until all three namespaces report a positive cost.
- **Scenario 12.** On the first cluster the EventListener Deployment did not become
  Available within the script's 180 seconds. The cause was not captured. The scenario
  passed unchanged on a fresh cluster.
- **Scenario 25.** The first attempt started while the test driver was still deleting
  the namespace it shares with scenario 12, which was a driver error. On the rerun the
  `nginx:1.16` scan downloaded Trivy's Java database (970 MiB that day) over a slow
  link, so the rejected run alone took about 23 minutes before it failed as intended.

## Additional checks

- **NetworkPolicy with kind's default CNI.** With scenario 04's policies applied on a
  default-CNI cluster, the allowed call succeeded, the blocked call timed out (exit 28)
  and DNS kept resolving. Current kind releases enforce NetworkPolicy without Calico.
- **A chosen Kubernetes version with `lab.sh`.** A cluster created with
  `kind create cluster --name cnpe-lab --image kindest/node:v1.37.0` worked with
  `./lab.sh start`, `task` and `check`. Running `start 02` and then `start 19` on it
  left `standard` as the default class, and scenario 19's claim bound.
- **kubectl image in scenarios 10 and 11.** Both pin `alpine/k8s:1.35.0`. Against a
  v1.37 API server that client is two minor versions behind, outside the supported
  skew, and both scenarios still passed. Hosted environments that run Kubernetes 1.35
  are within the supported skew.
- **ReplicaSet retry after a quota fix (scenario 19).** With a quota blocking Pod
  creation, raising the quota after 60 seconds produced the Pod 23 seconds later;
  raising it after 7 minutes produced the Pod about 4 minutes later. The delay grows
  with how long the ReplicaSet has been failing.
- **Prometheus address in scenario 16.** The task asks for `http://prom.obs.svc:9090`.
  The step text and the reference solution used the longer
  `http://prom.obs.svc.cluster.local:9090`, which this repository's verifier also
  accepts but a stricter check that compares the string does not. Both now use the
  short form.
- **Local port in scenario 12.** The step text and the reference solution forwarded
  local port 8080 to the EventListener. Where a hosted lab terminal already listens
  on local port 8080, the webhook call reaches the terminal instead of the listener.
  Both now forward local port 8090. The scenario passed again with that change on a
  fresh Kubernetes v1.37.0 cluster.

## Limits

- Hosted platforms were not tested by these runs. Any environment that installs
  Istio 1.30 from its default registry when a lab starts needs the same change for
  scenarios 07, 24 and 26.
- Image tags, charts and vulnerability databases remain mutable, so durations and
  finding counts describe these runs only.
- macOS testing substitutes native CLIs and local paths for the Linux downloads and
  `/root` paths of the browser setup.

## Reproduce

```bash
kind create cluster --name cnpe-lab --image kindest/node:v1.37.0
./testing/run-scenario.sh 07-argo-rollouts-canary
```

Reset the disposable cluster between independent scenarios when they reuse namespaces
or install competing controllers. Do not point the harness at a working cluster.
Run logs are retained in the book repository's `review/test-results-2026-12/` directory.
