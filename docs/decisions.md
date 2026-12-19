# Décisions

Chaque brique couvre un contrôle qu'aucune autre ne fait déjà. Ce qui reste dehors, et ce qui justifierait de l'ajouter, est dans la [Roadmap](roadmap.md).

## Signature sans clé

Une clé privée se stocke, se protège et se renouvelle. Ici, l'identité du workflow GitHub Actions fait foi : le certificat vit quelques minutes, et chaque signature est publique dans le journal Rekor.

**Ce que ça coûte** : une dépendance à l'infrastructure publique de Sigstore. En environnement régulé, une clé dans un KMS prend le relais, et seul le bloc `attestors` de la policy change.

## GHCR plutôt que Harbor

Kyverno lit les signatures et les SBOM directement sur GHCR, à côté du code et de la CI. Harbor apporterait un cache local, des quotas et une réplication, utiles à plusieurs équipes ou à un cluster isolé. Pour une seule image, il ajoute un registre à exploiter, avec ses certificats et sa synchronisation.

**Ce que ça coûte** : si GHCR est injoignable, aucun nouveau pod ne démarre.

## L'onglet Security plutôt que Dependency-Track

Dependency-Track suit les SBOM de tout un parc dans le temps. Pour une seule image, l'onglet Security de GitHub suffit : il garde l'historique des alertes sans serveur ni base de données.

Deux limites pèsent aussi sur ce cas précis :

- **Paquets Debian** : les avis de sécurité portent sur le paquet source, que Dependency-Track rapproche mal du paquet installé ([#6132](https://github.com/DependencyTrack/dependency-track/issues/6132)). Sur `python:3.13-slim`, la version 5.2.3 remonte 4 CVE, contre 89 CVE Debian avec Grype (décembre 2026).
- **OpenVEX** : il ne l'importe pas ([#7094](https://github.com/DependencyTrack/dependency-track/issues/7094)), alors que Grype le lit nativement.

**Ce que ça coûte** : pas de vue sur plusieurs applications, ni d'alerte quand une CVE paraît après le dernier build. L'onglet n'est visible que des personnes qui ont accès en écriture au dépôt ; le résumé du job, lui, est lisible par tout compte GitHub.

## Grype et Checkov plutôt que Trivy

Trivy couvre à lui seul l'image et la configuration, mais sa chaîne de publication a été compromise en mars 2026 ([GHSA-69fq-xp46-6x23](https://github.com/advisories/GHSA-69fq-xp46-6x23)). Un scanner s'exécute dans la CI, au plus près des jetons.

**Ce que ça coûte** : deux outils à tenir à jour au lieu d'un.

## Falco plutôt que Kubescape

Checkov contrôle déjà la configuration et Grype les CVE : il manque la détection à l'exécution. Falco signale un shell dans un conteneur avec ses règles par défaut. Kubescape couvre les trois sujets, mais repère ce shell par écart à un profil de comportement, à apprendre ou à écrire pour chaque application.

**Ce que ça coûte** : un shell lancé sans terminal échappe à la règle par défaut, et les alertes restent dans les logs de Falco.

## Un seul workflow, des outils épinglés

La chaîne se lit dans un seul fichier, `ci.yml`. La CI et le poste prennent les mêmes outils aux mêmes versions, par `devbox.json` et `uv.lock` : un échec de CI se rejoue en local.

**Ce que ça coûte** : chaque job installe tous les outils. Un cache limite l'effet.

## Helm et kubectl plutôt que GitOps

Le cluster est jetable : `task up` l'installe en une commande. Argo CD corrigerait des dérives qui n'ont pas le temps d'apparaître, sans ajouter de contrôle de sécurité. L'observabilité a [son propre lab](https://naqa92-portfolio-projects.github.io/observability-lab/).
