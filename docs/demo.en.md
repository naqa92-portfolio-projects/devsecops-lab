# Demo

## Deliberate failure injection in the lab — a healthy API that cannot scale {#admission}

This exercise deliberately makes the registry unreachable from Kyverno on a disposable kind cluster. [GitHub reported registry errors on December 10, 2026](https://www.githubstatus.com/incidents/b88q5hs9vljn) following a network disruption that overloaded its DNS service. The lab simulates the loss of connectivity with an unreachable outbound proxy. It does not recreate GitHub’s internal failure.

**Impact.** After a request for a second replica of the same version, the Deployment showed `1/2` ready. The original pod’s `/healthz` still returned `{"status": "ok"}`. Losing that pod would have left the service without a replacement.

**Diagnosis.** An image pull failure would leave a pod to inspect. The ReplicaSet wanted two pods and only one existed. Its `FailedCreate` event showed the admission webhook failing to resolve the digest at `https://ghcr.io/v2/` with `proxyconnect` and `connection refused`. [Kyverno v1.20.0](https://github.com/kyverno/kyverno/blob/v1.20.0/pkg/cel/policies/ivpol/engine/engine.go#L291-L320) failed while resolving the tag, before the kubelet could pull the image.

**Why restore connectivity?** Restarting the healthy pod risked losing the only serving instance. Allowing unverified images would undermine the [admission policy](decisions.md). Rolling back Kyverno’s proxy setting let the ReplicaSet retry without changing the app.

**Replay on a fresh lab only.** Run in a separate shell from the repository root after `task up`. Wait for the ReplicaSet event before restoring connectivity.

```bash
export KUBECONFIG="$PWD/.kube/config"
export HELM_CONFIG_HOME="$PWD/.helm" HELM_CACHE_HOME="$PWD/.helm/cache"
export HELM_DATA_HOME="$PWD/.helm/data" HELM_REPOSITORY_CONFIG="$PWD/.helm/repositories.yaml"
devbox run -- helm upgrade kyverno kyverno --repo https://kyverno.github.io/kyverno \
  --version 3.10.0 -n kyverno --reuse-values --wait \
  --set-json 'admissionController.container.extraEnvVars=[{"name":"HTTPS_PROXY","value":"http://127.0.0.1:1"},{"name":"NO_PROXY","value":".svc,.cluster.local,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16"}]'
devbox run -- kubectl -n kyverno rollout status deployment/kyverno-admission-controller
devbox run -- kubectl -n demo scale deployment/notes --replicas=2
devbox run -- kubectl -n demo get deploy,rs,pods
devbox run -- kubectl -n demo get events --field-selector reason=FailedCreate
pod=$(devbox run -q -- kubectl -n demo get pod -l app=notes -o jsonpath='{.items[0].metadata.name}')
devbox run -- kubectl get --raw "/api/v1/namespaces/demo/pods/${pod}:8080/proxy/healthz"
```

**Recovery.** Both pods became ready with the same digest. The final check confirmed that Kyverno still rejected an unsigned image.

```bash
devbox run -- helm rollback kyverno 1 -n kyverno --wait
devbox run -- kubectl -n demo rollout status deployment/notes --timeout=200s
devbox run -- kubectl -n demo get pods -l app=notes -o 'custom-columns=READY:.status.containerStatuses[0].ready,IMAGE:.spec.containers[0].image'
devbox run -- task demo:unsigned
```

## Testing the controls

Six scenarios, to run after `task up`. Each command fails if the expected reaction does not happen: `task verify` runs them all. The lab's own messages are in French.

![task verify: nine checks passed](img/verify.png)

## 1. Who may enter

```bash
devbox run -- task demo:unsigned
```

The image is the application's own, byte for byte. Only the signature is missing, and Kyverno rejects it:

```text
Error from server: […] Policy signed-images failed: image non signée par la CI de devsecops-lab
```

```bash
devbox run -- task demo:foreign-signer
```

Same image again, this time with a valid signature issued by another workflow of the same repository. It is rejected just the same: a signature is not enough, it has to be the one from `ci.yml` on `main`.

```bash
devbox run -- task demo:registry
```

```text
Policy allowed-registry failed: image hors du registre ghcr.io/naqa92-portfolio-projects/devsecops-lab
```

## 2. With which privileges

```bash
devbox run -- task demo:root
```

The image is signed, but the pod asks to run as root. Pod Security, built into Kubernetes, rejects it (`violates PodSecurity "restricted:latest"`).

## 3. What happens next

```bash
devbox run -- task demo:shell
```

Admission says nothing about what happens to a pod once it is in. The command opens a shell in the application, and Falco reports it within seconds:

```text
Notice A shell was spawned in a container with an attached terminal | […] user_uid=65532 process=sh
parent=containerd-shim command=sh -c id […] k8s_pod_name=notes-6bd6f6d977-z54hs k8s_ns_name=demo
```

## 4. A dismissed CVE

```bash
devbox run -- task demo:vex
```

```text
apt             3.0.4   deb   CVE-2011-3374   Negligible   (suppressed by VEX)
libapt-pkg7.0   3.0.4   deb   CVE-2011-3374   Negligible   (suppressed by VEX)
```

The justification lives in the repository: see [Handling a CVE](vulnerabilites.md).
