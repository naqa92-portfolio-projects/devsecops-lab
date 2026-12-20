# Architecture

```mermaid
flowchart LR
  PR["Pull request"] --> S["gitleaks · Semgrep · Checkov"]
  S --> I["Build · SBOM Syft<br/>Grype + VEX"]
  I -->|main seulement| P["Push · signature cosign<br/>SBOM attesté"]
  P --> G[("GHCR")]
  S & I -.->|SARIF| SEC["Onglet Security"]
  subgraph kind["Cluster kind"]
    K{"Kyverno<br/>Pod Security"} -->|admise| A["notes"]
    F["Falco"] -.->|surveille| A
  end
  G --> K
```

## La CI

`ci.yml` enchaîne trois étapes :

| Job | Rôle | Droits |
|---|---|---|
| `secrets-scan` | gitleaks sur tout l'historique git | lecture |
| `lint-python` | ruff et audit des dépendances Python | lecture |
| `code`, `config` | scans du dépôt, en parallèle | lecture, envoi SARIF |
| `image` | construit l'image, écrit son SBOM, la scanne | lecture, envoi SARIF |
| `publish` | pousse l'image scannée, la signe, atteste son SBOM | écriture GHCR, jeton OIDC |

Le job `publish` est le seul à pouvoir publier et signer, et il ne tourne que sur `main`. Une pull request ne peut donc pas produire une image que le cluster accepterait. Il ne reconstruit rien : il reprend l'archive de l'image que `image` a scannée.

`latest` n'est déplacé qu'après vérification de la signature et du SBOM.

La CI et le poste lancent les mêmes tâches : `task scan:code` donne le même résultat des deux côtés.

## L'admission

Le namespace `demo` applique trois contrôles à chaque pod, y compris aux conteneurs ajoutés par `kubectl debug` :

| Contrôle | Fichier | Ce qui est exigé |
|---|---|---|
| `signed-images` | `policies/signed-images.yaml` | signature et SBOM émis par `ci.yml` sur `main` |
| `allowed-registry` | `policies/allowed-registry.yaml` | image du dépôt GHCR du lab |
| Pod Security | `k8s/namespace.yaml` | profil `restricted` |

La signature ne dépend d'aucune clé. cosign présente le jeton OIDC du workflow à Sigstore, qui délivre un certificat valable quelques minutes au nom de ce workflow. Kyverno vérifie ce nom : `ci.yml@refs/heads/main` dans ce dépôt, et rien d'autre.

`k8s/app.yaml` référence le tag `latest`. Kyverno le remplace par le digest qu'il vient de vérifier : déplacer le tag ensuite ne change pas ce qui tourne.

## L'exécution

Falco lit les appels système du nœud par eBPF. Le lab utilise ses règles par défaut, dont celle qui signale un terminal ouvert dans un conteneur.

## Les limites

- **Le droit d'écrire sur `main` fait partie de la chaîne de confiance** : qui peut y pousser peut faire signer une image.
- **L'admission dépend de Sigstore et de GHCR** : s'ils sont injoignables, aucun nouveau pod n'entre dans `demo` (`failurePolicy: Fail`). Les pods en place continuent de tourner.
- **Le contrôle porte sur le namespace `demo`**, pas sur les composants du cluster.
