# Démo

## Panne volontairement provoquée en lab — une API saine qui ne peut plus monter en charge {#admission}

Cet exercice rend volontairement le registre inaccessible depuis Kyverno sur un cluster kind jetable. [Le 10 décembre 2026, GitHub a signalé des erreurs sur ses registres](https://www.githubstatus.com/incidents/b88q5hs9vljn) après une perturbation réseau qui a surchargé son service DNS. Le lab reproduit la perte de connectivité avec un proxy sortant injoignable. Il ne reproduit pas la panne interne de GitHub.

**Impact.** Après la demande d’une deuxième réplique de la même version, le Deployment affichait `1/2` prêt. Le premier pod répondait toujours `{"status": "ok"}` sur `/healthz`. Si ce pod tombait, le service ne pouvait plus le remplacer.

**Diagnostic.** Un échec de téléchargement d’image aurait laissé un pod à inspecter. Le ReplicaSet en demandait deux et un seul existait. Son événement `FailedCreate` indiquait que le webhook d’admission échouait à résoudre le digest sur `https://ghcr.io/v2/` avec `proxyconnect` et `connection refused`. [Kyverno v1.20.0](https://github.com/kyverno/kyverno/blob/v1.20.0/pkg/cel/policies/ivpol/engine/engine.go#L291-L320) bloquait dès la résolution du tag, avant tout téléchargement par le kubelet.

**Pourquoi rétablir la connexion ?** Redémarrer le pod sain risquait de faire tomber la dernière instance disponible. Accepter des images non vérifiées aurait compromis le [contrôle à l’admission](decisions.md). Annuler le réglage de proxy de Kyverno a permis au ReplicaSet de réessayer sans toucher à l’application.

**Rejeu sur un lab neuf uniquement.** Depuis la racine du dépôt, dans un shell dédié après `task up`, attendez l’événement du ReplicaSet avant de rétablir la connexion.

```bash
export KUBECONFIG="$PWD/.kube/config"
export HELM_CONFIG_HOME="$PWD/.helm" HELM_CACHE_HOME="$PWD/.helm/cache"
export HELM_DATA_HOME="$PWD/.helm/data" HELM_REPOSITORY_CONFIG="$PWD/.helm/repositories.yaml"
devbox run -- helm upgrade kyverno kyverno --repo https://kyverno.github.io/kyverno \
  --version 3.10.0 -n kyverno --reuse-values --wait \
  --set-json 'admissionController.container.extraEnvVars=[{"name":"HTTPS_PROXY","value":"http://127.0.0.1:1"},{"name":"NO_PROXY","value":".svc,.cluster.local,10.0.0.0/8,172.16.0.0/12,192.168.0.0/16"}]'
devbox run -- kubectl -n kyverno rollout status deployment/kyverno-admission-controller
devbox run -- kubectl -n demo scale deployment/notes --replicas=2
devbox run -- kubectl -n demo get deploy,rs,pods
devbox run -- kubectl -n demo get events --field-selector reason=FailedCreate
pod=$(devbox run -q -- kubectl -n demo get pod -l app=notes -o jsonpath='{.items[0].metadata.name}')
devbox run -- kubectl get --raw "/api/v1/namespaces/demo/pods/${pod}:8080/proxy/healthz"
```

**Retour à la normale.** Les deux pods sont devenus prêts avec le même digest. Le dernier test a confirmé que Kyverno refusait toujours une image non signée.

```bash
devbox run -- helm rollback kyverno 1 -n kyverno --wait
devbox run -- kubectl -n demo rollout status deployment/notes --timeout=200s
devbox run -- kubectl -n demo get pods -l app=notes -o 'custom-columns=READY:.status.containerStatuses[0].ready,IMAGE:.spec.containers[0].image'
devbox run -- task demo:unsigned
```

## Vérifier les contrôles

Six scénarios, à jouer après `task up`. Chaque commande échoue si la réaction attendue n'a pas lieu : `task verify` les enchaîne tous.

![task verify : neuf contrôles réussis](img/verify.png)

## 1. Qui a le droit d'entrer

```bash
devbox run -- task demo:unsigned
```

L'image est la même que celle de l'application, octet pour octet. Seule la signature manque, et Kyverno refuse :

```text
Error from server: […] Policy signed-images failed: image non signée par la CI de devsecops-lab
```

```bash
devbox run -- task demo:foreign-signer
```

Toujours la même image, cette fois avec une signature valide, émise par un autre workflow du même dépôt. Le refus est identique : une signature ne suffit pas, il faut celle de `ci.yml` sur `main`.

```bash
devbox run -- task demo:registry
```

```text
Policy allowed-registry failed: image hors du registre ghcr.io/naqa92-portfolio-projects/devsecops-lab
```

## 2. Avec quels droits

```bash
devbox run -- task demo:root
```

L'image est signée, mais le pod demande à tourner en root. Pod Security, intégré à Kubernetes, le refuse (`violates PodSecurity "restricted:latest"`).

## 3. Ce qui se passe ensuite

```bash
devbox run -- task demo:shell
```

L'admission ne dit rien de ce qui arrive à un pod déjà admis. La commande ouvre un shell dans l'application, et Falco le signale en quelques secondes :

```text
Notice A shell was spawned in a container with an attached terminal | […] user_uid=65532 process=sh
parent=containerd-shim command=sh -c id […] k8s_pod_name=notes-6bd6f6d977-z54hs k8s_ns_name=demo
```

## 4. Une CVE écartée

```bash
devbox run -- task demo:vex
```

```text
apt             3.0.4   deb   CVE-2011-3374   Negligible   (suppressed by VEX)
libapt-pkg7.0   3.0.4   deb   CVE-2011-3374   Negligible   (suppressed by VEX)
```

La justification est dans le dépôt : voir [Traiter une CVE](vulnerabilites.md).
