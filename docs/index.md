# devsecops-lab

## Ce que j’ai construit

Dans ce lab personnel, j’ai relié la CI d’une API à son admission sur Kubernetes. La CI analyse le code, inventorie les composants et signe l’image. Le cluster refuse même une image signée si elle vient du mauvais workflow (`task demo:foreign-signer`). [Voir le parcours](architecture.md).

## Pourquoi ce choix

Une signature seule ne dit pas qui a construit l’image. Je vérifie l’identité du workflow de publication avec Kyverno. J’évite de gérer une clé privée, au prix d’une dépendance à Sigstore et au registre. [Décisions](decisions.md).

## Panne volontairement provoquée en lab

L’exercice coupe volontairement l’accès de Kyverno au registre. L’API répond toujours, mais la montée en charge reste bloquée à une réplique sur deux. Aucun second pod à inspecter. L’indice décisif est un événement `FailedCreate` sur le ReplicaSet. [Diagnostic et retour à la normale](demo.md#admission).

![Workflow de la CI : scans, image puis publication signée, tous verts](img/ci-graph.png)

## Explorer le lab

- **Contrôles sur chaque pull request** : secrets (gitleaks), code (Semgrep), configuration (Checkov) et image (Grype). Un seul échec empêche la publication de l'image, et les constats alimentent l'onglet Security de GitHub.
- **Une image traçable** : son SBOM est généré par Syft, puis signé avec elle par cosign, sans clé à protéger.
- **Un cluster qui vérifie** : Kyverno contrôle la signature et le SBOM avant de laisser entrer un pod, puis fige l'image par son digest.
- **Une exception justifiée** : une CVE sans objet est écartée par une déclaration OpenVEX, relue en pull request. Voir [Traiter une CVE](vulnerabilites.md).
- **Une détection à l'exécution** : un shell ouvert dans le conteneur déclenche une alerte Falco. Voir la [Démo](demo.md).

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
