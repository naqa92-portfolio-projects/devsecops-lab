# Roadmap

What the lab leaves out to stay readable, and what would justify adding it. The arguments are in the [Decisions](decisions.md).

## Components left out

| Component | What it would bring | What would justify it |
|---|---|---|
| Harbor | local cache, quotas, replication, pull blocking based on CVEs | a cluster without Internet access, several teams, and a maintained Grype scanner for Harbor |
| Dependency-Track | SBOM tracking across applications, alerts on new CVEs | several images to follow, and a fix for Debian matching ([#6132](https://github.com/DependencyTrack/dependency-track/issues/6132)) |
| Kubescape | cluster posture (CIS, NSA), behaviour profiles | a long-lived cluster to audit; since version 1.43, its chart can also send SBOMs to Dependency-Track |
| OpenBao and External Secrets | secrets out of Git, rotation | an application that has a secret |
| Argo CD | deployment from Git, drift correction | a cluster that stays up |

## Checks to add

| Topic | Why |
|---|---|
| SLSA provenance | prove which commit and which base the image comes from, and require it at admission |
| Scheduled scan of the published image | catch a CVE published after the last build |
| Expiry of VEX statements | an exception accepted today must be reviewed later |
| Falco alert routing | an alert in a log warns nobody |
| Dynamic analysis (DAST) | test the running API, not only its code |
