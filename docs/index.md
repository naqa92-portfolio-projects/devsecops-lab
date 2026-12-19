# devsecops-lab

Une petite API traverse une chaîne DevSecOps complète, de la pull request au cluster. La CI scanne, inventorie et signe son image ; le cluster refuse toute image qui ne vient pas de cette CI ; Falco surveille ce qui tourne.

![Workflow de la CI : scans, image puis publication signée, tous verts](img/ci-graph.png)

## Ce que le lab montre

- **Contrôles sur chaque pull request** : secrets (gitleaks), code (Semgrep), configuration (Checkov) et image (Grype). Un seul échec empêche la publication de l'image, et les constats alimentent l'onglet Security de GitHub.
- **Une image traçable** : son SBOM est généré par Syft, puis signé avec elle par cosign, sans clé à protéger.
- **Un cluster qui vérifie** : Kyverno contrôle la signature et le SBOM avant de laisser entrer un pod, puis fige l'image par son digest.
- **Une exception justifiée** : une CVE sans objet est écartée par une déclaration OpenVEX, relue en pull request. Voir [Traiter une CVE](vulnerabilites.md).
- **Une détection à l'exécution** : un shell ouvert dans le conteneur déclenche une alerte Falco. Voir la [Démo](demo.md).

Le lab reprend l'essentiel d'une plateforme de gouvernance d'images bien plus large que j'ai construite avant lui. Ce que j'en ai retiré, et pourquoi : [Décisions](decisions.md).

## Lancer le lab

Prérequis : Linux ou WSL2, Docker et [devbox](https://www.jetify.com/devbox), qui fournit les outils aux versions du dépôt.

```bash
git clone https://github.com/naqa92-portfolio-projects/devsecops-lab.git
cd devsecops-lab
devbox run -- task up       # cluster kind, Kyverno, Falco, application
devbox run -- task verify   # vérifie de bout en bout ce que cette documentation affirme
```

| Commande | Effet |
|---|---|
| `task demo:unsigned` | une image sans signature est refusée |
| `task demo:foreign-signer` | une image signée par un autre workflow est refusée |
| `task demo:registry` | une image de Docker Hub est refusée |
| `task demo:root` | un pod lancé en root est refusé |
| `task demo:shell` | un shell dans l'application déclenche une alerte |
| `task demo:vex` | une CVE est écartée par sa déclaration VEX |
| `task scan:secrets`, `scan:code`, `scan:config`, `image` | les contrôles de la CI, sur le poste |
| `task down` | supprime le cluster |
