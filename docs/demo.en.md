# Demo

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
