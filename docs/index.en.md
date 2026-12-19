# devsecops-lab

A small API goes through a complete DevSecOps chain, from pull request to cluster. CI scans, inventories and signs its image; the cluster rejects any image that does not come from that CI; Falco watches what runs.

![CI workflow: scans, image, then signed publication, all green](img/ci-graph.png)

## What the lab shows

- **Checks on every pull request**: secrets (gitleaks), code (Semgrep), configuration (Checkov) and image (Grype). A single failure blocks the image from being published, and findings feed GitHub's Security tab.
- **A traceable image**: Syft generates its SBOM, and cosign signs both, with no key to protect.
- **A cluster that verifies**: Kyverno checks the signature and the SBOM before letting a pod in, then pins the image to its digest.
- **A justified exception**: a CVE that does not apply is dismissed by an OpenVEX statement, reviewed in a pull request. See [Handling a CVE](vulnerabilites.md).
- **Runtime detection**: a shell opened in the container triggers a Falco alert. See the [Demo](demo.md).

Why each component was chosen, and what it costs: [Decisions](decisions.md).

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
