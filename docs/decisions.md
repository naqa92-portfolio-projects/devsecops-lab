# Décisions

Avant ce lab, j'ai construit une plateforme de gouvernance d'images complète : Harbor, Dependency-Track, Kubescape, Argo CD, OpenBao et un service Python pour les relier. Elle fonctionnait, mais la glu et ses tests pesaient plus que les contrôles eux-mêmes. Ce lab garde les contrôles et retire ce qui les entourait. Les conditions d'un retour sont dans la [Roadmap](roadmap.md).

## GHCR seul plutôt que Harbor

**Pourquoi.** Harbor s'installe en quelques options. C'est ce qui vient avec qui coûte : certificats pour que Kyverno le joigne, réplication depuis GHCR, miroir sur les nœuds. Son scanner par défaut est Trivy, que j'écarte, et je n'ai pas trouvé d'adaptateur Grype mûr. Il ne resterait qu'un registre de plus entre GHCR et le cluster, alors que Kyverno vérifie les signatures directement sur GHCR.

**Ce que ça coûte.** Pas de cache local, de quotas ni de blocage du téléchargement selon les CVE. Si GHCR tombe, rien de nouveau ne démarre.

**Aussi écarté.** zot, un registre en un seul pod, plus simple que Harbor, mais dont l'image standard embarque la bibliothèque Trivy.

## L'onglet Security plutôt que Dependency-Track

**Pourquoi.** Dependency-Track suit les SBOM dans le temps, mais il rapproche mal les paquets Debian des avis de sécurité, publiés par paquet source ([#6132](https://github.com/DependencyTrack/dependency-track/issues/6132)). Sur `python:3.13-slim`, en décembre 2026, j'ai obtenu 4 CVE avec Dependency-Track 5.2.3, avis Debian 13 chargés, et 89 CVE Debian avec Grype. Il n'importe pas non plus OpenVEX ([#7094](https://github.com/DependencyTrack/dependency-track/issues/7094)) : ma première version avait besoin d'un service maison pour convertir les déclarations. Grype lit OpenVEX nativement, et ce service a disparu.

**Ce que ça coûte.** Pas de vue sur plusieurs applications, ni d'alerte quand une nouvelle CVE touche une image déjà publiée. L'onglet Security n'est visible que des personnes qui ont accès en écriture au dépôt ; le résumé du job, lui, est lisible par tout compte GitHub.

## Falco plutôt que Kubescape

**Pourquoi.** Kubescape couvre la posture, les CVE et l'exécution. Mais il juge un shell anormal par comparaison avec un profil appris, que j'avais dû écrire à la main pour ma démo. Falco a une règle prête pour ce cas. Ici, la posture est déjà contrôlée par Checkov et les CVE par Grype : il ne manquait que l'exécution.

**Ce que ça coûte.** Un shell lancé sans terminal échappe à la règle par défaut. Les alertes restent dans les logs de Falco : rien ne les route.

## Grype et Checkov plutôt que Trivy

Trivy fait les deux, mais sa chaîne de publication a été compromise en mars 2026 ([GHSA-69fq-xp46-6x23](https://github.com/advisories/GHSA-69fq-xp46-6x23)). Un scanner s'exécute dans la CI, au plus près des jetons : je préfère deux outils séparés.

## Signature sans clé

Une clé privée devrait être stockée, protégée et renouvelée. Ici, l'identité du workflow fait foi et chaque signature est publique dans le journal Rekor.

**Ce que ça coûte.** Une dépendance à l'infrastructure publique de Sigstore. En environnement régulé, une clé dans un KMS prend le relais : seul le bloc `attestors` de la policy change.

## Un seul workflow, des outils épinglés

Les étapes de la chaîne sont le sujet du lab : elles se lisent dans un seul fichier. La CI et le poste prennent les mêmes outils, par `devbox.json` et `uv.lock`, donc un échec de CI se rejoue en local.

**Ce que ça coûte.** Chaque job installe tous les outils, ce qui allonge la CI. Un cache limite l'effet.

## Pas de GitOps ni d'observabilité

`task up` installe tout avec Helm et `kubectl`. Argo CD et Grafana ajouteraient des composants sans ajouter de contrôle. L'observabilité a [son propre lab](https://naqa92-portfolio-projects.github.io/observability-lab/).
