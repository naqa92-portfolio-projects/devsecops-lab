# Decisions

Each component covers a check that no other one already does. What stays out, and what would justify adding it, is in the [Roadmap](roadmap.md).

## Keyless signing

A private key has to be stored, protected and rotated. Here, the identity of the GitHub Actions workflow is what counts: the certificate lives a few minutes, and every signature is public in the Rekor log.

**What it costs**: a dependency on Sigstore's public infrastructure. In a regulated environment, a key in a KMS takes over, and only the policy's `attestors` block changes.

## GHCR rather than Harbor

Kyverno reads signatures and SBOMs directly from GHCR, next to the code and the CI. Harbor would bring a local cache, quotas and replication, useful to several teams or to an isolated cluster. For a single image, it adds a registry to operate, with its certificates and its synchronisation.

**What it costs**: if GHCR is unreachable, no new pod starts.

## The Security tab rather than Dependency-Track

Dependency-Track follows the SBOMs of a whole estate over time. For a single image, GitHub's Security tab is enough: it keeps the alert history without a server or a database.

Two limits also matter in this specific case:

- **Debian packages**: security advisories target the source package, which Dependency-Track matches poorly with the installed package ([#6132](https://github.com/DependencyTrack/dependency-track/issues/6132)). On `python:3.13-slim`, version 5.2.3 reports 4 CVEs, against 89 Debian CVEs with Grype (December 2026).
- **OpenVEX**: it does not import it ([#7094](https://github.com/DependencyTrack/dependency-track/issues/7094)), while Grype reads it natively.

**What it costs**: no view across applications, and no alert when a CVE is published after the last build. The tab is only visible to people with write access to the repository; the job summary can be read by any GitHub account.

## Grype and Checkov rather than Trivy

Trivy alone covers both image and configuration, but its release pipeline was compromised in March 2026 ([GHSA-69fq-xp46-6x23](https://github.com/advisories/GHSA-69fq-xp46-6x23)). A scanner runs inside CI, right next to the tokens.

**What it costs**: two tools to keep up to date instead of one.

## Falco rather than Kubescape

Checkov already checks the configuration and Grype the CVEs: runtime detection is what is missing. Falco reports a shell in a container with its default rules. Kubescape covers all three topics, but spots that shell as a deviation from a behaviour profile, which has to be learned or written for each application.

**What it costs**: a shell started without a terminal escapes the default rule, and alerts stay in Falco's logs.

## A single workflow, pinned tools

The chain reads in a single file, `ci.yml`. CI and the workstation use the same tools at the same versions, through `devbox.json` and `uv.lock`: a CI failure can be replayed locally.

**What it costs**: every job installs all the tools. A cache limits the effect.

## Helm and kubectl rather than GitOps

The cluster is disposable: `task up` installs it in one command. Argo CD would fix drifts that have no time to appear, without adding any security check. Observability has [its own lab](https://naqa92-portfolio-projects.github.io/observability-lab/en/).
