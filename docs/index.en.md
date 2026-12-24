# devsecops-lab

## What I built

In this personal lab I connected an API’s CI pipeline to Kubernetes admission. CI scans the code, inventories components and signs the image. The cluster rejects even a signed image if it came from the wrong workflow (`task demo:foreign-signer`). [Architecture](architecture.md).

## Why I chose this design

A signature alone does not tell me who built the image. I use Kyverno to check the publishing workflow’s identity. This saves me managing a private key at the cost of relying on Sigstore and the registry. [Design decisions](decisions.md).

## Deliberate failure injection in the lab

This exercise deliberately cuts off Kyverno’s access to the registry. The API still responds, but scaling stalls at one of two replicas. There is no second pod to inspect. The decisive clue is a `FailedCreate` event on the ReplicaSet. [Diagnosis and recovery](demo.md#admission).

![CI workflow: scans, image, then signed publication, all green](img/ci-graph.png)

## Explore the lab

- **Checks on every pull request**: secrets (gitleaks), code (Semgrep), configuration (Checkov) and image (Grype). A single failure blocks the image from being published, and findings feed GitHub's Security tab.
- **A traceable image**: Syft generates its SBOM, and cosign signs both, with no key to protect.
- **A cluster that verifies**: Kyverno checks the signature and the SBOM before letting a pod in, then pins the image to its digest.
- **A justified exception**: a CVE that does not apply is dismissed by an OpenVEX statement, reviewed in a pull request. See [Handling a CVE](vulnerabilites.md).
- **Runtime detection**: a shell opened in the container triggers a Falco alert. See the [Demo](demo.md).

## Run the lab

Prerequisites: Linux or WSL2, Docker and [devbox](https://www.jetify.com/devbox), which provides the tools at the versions pinned in the repository.

```bash
git clone https://github.com/naqa92-portfolio-projects/devsecops-lab.git
cd devsecops-lab
devbox run -- task up       # kind cluster, Kyverno, Falco, application
devbox run -- task verify   # checks end to end what this documentation claims
```

| Command | Effect |
|---|---|
| `task demo:unsigned` | an unsigned image is rejected |
| `task demo:foreign-signer` | an image signed by another workflow is rejected |
| `task demo:registry` | an image from Docker Hub is rejected |
| `task demo:root` | a pod running as root is rejected |
| `task demo:shell` | a shell in the application triggers an alert |
| `task demo:vex` | a CVE is dismissed by its VEX statement |
| `task scan:secrets`, `scan:code`, `scan:config`, `image` | the CI checks, run locally |
| `task down` | deletes the cluster |
