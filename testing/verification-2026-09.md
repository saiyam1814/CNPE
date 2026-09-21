# Local verification: September 2026

All 28 scenarios passed setup, the worked solution and every scenario verifier
across the 20 and 21 September runs. These results cover local kind execution.
Hosted Killercoda and KodeKloud checks remain pending; updating the GitHub sources
does not complete those platform checks.

## Environment and coverage

- Kubernetes 1.35.1, Calico 3.32.1, macOS arm64 host.
- Separate kubeconfigs, temporary working directories and Helm configuration.
- The 21 September runs used kubectl 1.34.1. The container-based kubectl steps use
  the pinned image recorded in each scenario.
- macOS testing substitutes native CLIs and local paths for the Linux downloads
  and `/root` paths in the browser setup. It does not test Killercoda's traffic
  links, CHECK integration, VM capacity or every supported architecture.

On 20 September, scenarios 01, 03, 04, 05, 06, 07, 09, 10, 11, 13, 14, 15, 16,
17, 18, 19, 22, 23 and 28 passed.

The remaining nine passed on 21 September:

| Scenario | Observed result |
|---|---|
| 02 PVCs | Both 512Mi claims bound to the required StorageClasses; both Deployments available. |
| 08 Blue/green | Active nginx 1.25 and preview 1.26 observed before manual promotion; green became stable and the old Deployment was scaled to zero. |
| 12 Tekton Triggers | Manual smoke run succeeded; an HTTP webhook created a successful run with revision `4f2c1ab`. |
| 20 RBAC | Required namespace permissions allowed; deletion, Secrets access and cross-namespace deployment creation denied. |
| 21 Pod Security | Baseline warnings observed for fleet-2 and fleet-4; only those namespaces marked for hardening. |
| 24 Istio | Storefront returned HTTP 200; reporting returned HTTP 403. |
| 25 Trivy gate | The nginx run reported 39 CRITICAL findings, scan exited 1 and deploy never started. The distroless run reported zero CRITICAL findings, succeeded and created the requested Deployment. |
| 26 Flagger | Canary weights 20, 40, 60, 80 and 100 observed; promotion succeeded with the primary on nginx 1.26. |
| 27 Linkerd | Server alone denied both callers; authorization then allowed storefront (200) and denied reporting (403). Native proxy sidecar and `restartPolicy: Always` confirmed. |

The additional runs used fresh `cnpe-review-remaining` and `cnpe-review-linkerd`
clusters. Linkerd was isolated from Istio. Lab 26 reused the Istio installation
from lab 24; lab 25 reused the Tekton controllers from lab 12 after deleting and
recreating the exercise namespace. These were not nine separate fresh clusters.

Lab 25 checks the pipeline gate and Deployment creation; it does not establish
application readiness for the distroless base image. Image tags and vulnerability
databases can change, so the reported counts describe these runs.

## Corrections and additional checks

- Labs 02 and 20 now honor `CNPE_WORKDIR` when checking saved files. Removing the
  expected file failed verification; restoring it passed.
- Labs 24 and 27 previously accepted a failed reporting probe as a denial. Both
  now require HTTP 403. Simulated failed execs are rejected, while the live
  allow/deny checks pass.
- Lab 25 now distinguishes an in-progress `Succeeded=Unknown` condition from a
  terminal `Succeeded=False` result. The in-progress negative fixture is rejected.
- The earlier runs include negative Workflow checks, Crossplane schema and
  ownership/lifecycle checks, enforced UDP/TCP DNS policies, and Flux drift repair.
- Course lint passes for all 28 scenarios; `bash -n` passes for 144 shell scripts.

Setup/session logs and regression evidence are retained separately in the book
repository's `review/test-results/` directory. The manuscript remains unpublished.

## Reproduce and finish platform checks

Use the disposable local runner described in the repository README. For an
explicit setup/solution/verifier run against that cluster:

```bash
./lab.sh cluster --cni calico
./testing/run-scenario.sh 02-pvc-storageclasses
```

Reset the disposable cluster between independent labs when they reuse namespaces
or install competing controllers. Do not point the harness at a working cluster.
See [the platform checklist](KILLERCODA-QA.md) for checks to run against the updated
hosted course. Those checks and Nourhan's separate course platform are outside
this local result.

Relevant primary references: [Linkerd native sidecars](https://linkerd.io/docs/features/native-sidecars/)
and [Tekton PipelineRun status](https://tekton.dev/docs/pipelines/pipelineruns/#monitoring-execution-status).
