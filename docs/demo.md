# Démo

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
