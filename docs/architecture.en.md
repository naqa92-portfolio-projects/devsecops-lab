# Architecture

```mermaid
flowchart LR
  PR["Pull request"] --> S["gitleaks · Semgrep · Checkov"]
  S --> I["Build · Syft SBOM<br/>Grype + VEX"]
  I -->|main only| P["Push · cosign signature<br/>attested SBOM"]
  P --> G[("GHCR")]
  S & I -.->|SARIF| SEC["Security tab"]
  subgraph kind["kind cluster"]
    K{"Kyverno<br/>Pod Security"} -->|admitted| A["notes"]
    F["Falco"] -.->|watches| A
  end
  G --> K
```

## CI

`ci.yml` runs three stages:

| Job | Role | Permissions |
|---|---|---|
| `secrets-scan` | gitleaks over the whole git history | read |
| `lint-python` | ruff and Python dependency audit | read |
| `code`, `config` | repository scans, in parallel | read, SARIF upload |
| `image` | builds the image, writes its SBOM, scans it | read, SARIF upload |
| `publish` | pushes the scanned image, signs it, attests its SBOM | GHCR write, OIDC token |

`publish` is the only job that can publish and sign, and it only runs on `main`. A pull request therefore cannot produce an image the cluster would accept. It rebuilds nothing: it takes the archive of the image that `image` scanned.

`latest` only moves once the signature and the SBOM have been verified.

CI and the workstation run the same tasks: `task scan:code` gives the same result on both sides.

## Admission

The `demo` namespace applies three checks to every pod, including containers added by `kubectl debug`:

| Check | File | What is required |
|---|---|---|
| `signed-images` | `policies/signed-images.yaml` | signature and SBOM issued by `ci.yml` on `main` |
| `allowed-registry` | `policies/allowed-registry.yaml` | image from the lab's GHCR repository |
| Pod Security | `k8s/namespace.yaml` | `restricted` profile |

The signature relies on no key. cosign presents the workflow's OIDC token to Sigstore, which issues a certificate valid for a few minutes in the name of that workflow. Kyverno checks that name: `ci.yml@refs/heads/main` in this repository, and nothing else.

`k8s/app.yaml` references the `latest` tag. Kyverno replaces it with the digest it has just verified: moving the tag afterwards does not change what runs.

## Runtime

Falco reads the node's system calls through eBPF. The lab uses its default rules, including the one that reports a terminal opened in a container.

## Limits

- **Write access to `main` is part of the chain of trust**: whoever can push there can get an image signed.
- **Admission depends on Sigstore and GHCR**: if they are unreachable, no new pod enters `demo` (`failurePolicy: Fail`). Running pods keep running.
- **Only the `demo` namespace is covered**, not the cluster components.
