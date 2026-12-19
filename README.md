# devsecops-lab

Une chaîne DevSecOps complète autour d'une petite API : la CI scanne, inventorie et signe l'image, le cluster refuse tout ce qui ne vient pas d'elle, et Falco surveille ce qui tourne.

**Documentation : https://naqa92-portfolio-projects.github.io/devsecops-lab/**

🇬🇧 English documentation: https://naqa92-portfolio-projects.github.io/devsecops-lab/en/

| | |
|---|---|
| Secrets, code, configuration | gitleaks, Semgrep et Checkov sur chaque pull request ; un échec empêche la publication |
| Image | SBOM CycloneDX (Syft), CVE (Grype), exceptions OpenVEX relues en pull request |
| Signature | cosign sans clé, par l'identité du workflow GitHub Actions |
| Admission | Kyverno vérifie la signature et le SBOM, Pod Security `restricted` |
| Exécution | Falco (eBPF) |

```bash
devbox run -- task up               # cluster kind, Kyverno, Falco, application
devbox run -- task verify           # vérification de bout en bout
devbox run -- task demo:unsigned    # une image sans signature est refusée
devbox run -- task down
```

Démo pas à pas, architecture et décisions : voir la [documentation](https://naqa92-portfolio-projects.github.io/devsecops-lab/).
