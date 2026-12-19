# Roadmap

Ce que j'ai écarté pour garder le lab lisible, et ce qui justifierait de l'ajouter. Les arguments complets sont dans les [Décisions](decisions.md).

## Briques écartées

| Brique | Ce qu'elle apporterait | Ce qui la justifierait |
|---|---|---|
| Harbor | cache local, quotas, réplication, blocage du téléchargement selon les CVE | un cluster sans accès à Internet, plusieurs équipes, et un scanner Grype maintenu pour Harbor |
| Dependency-Track | suivi des SBOM de plusieurs applications, alerte sur une nouvelle CVE | plusieurs images à suivre, et la correction du rapprochement Debian ([#6132](https://github.com/DependencyTrack/dependency-track/issues/6132)) |
| Kubescape | posture du cluster (CIS, NSA), profils de comportement | un cluster durable à auditer ; depuis sa version 1.43, son chart sait aussi envoyer les SBOM à Dependency-Track |
| OpenBao et External Secrets | secrets hors de Git, rotation | une application qui a un secret |
| Argo CD | déploiement depuis Git, correction des dérives | un cluster qui reste allumé |

## Contrôles à ajouter

| Sujet | Pourquoi |
|---|---|
| Provenance SLSA | prouver de quel commit et de quelle base l'image est issue, et l'exiger à l'admission |
| Scan planifié de l'image publiée | voir une CVE parue après le dernier build |
| Échéance des déclarations VEX | une exception acceptée aujourd'hui doit être relue plus tard |
| Routage des alertes Falco | une alerte dans un log n'avertit personne |
| Analyse dynamique (DAST) | tester l'API en marche, pas seulement son code |
