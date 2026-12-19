#!/usr/bin/env bash
# Joue un scénario et ne sort en 0 que si la réaction attendue a été observée.
set -euo pipefail

SCENARIO="${1:?usage: demo.sh unsigned|foreign-signer|registry|root|shell|vex}"
REPO=ghcr.io/naqa92-portfolio-projects/devsecops-lab

# Pod conforme au profil restricted : seule la règle visée par le scénario peut le refuser.
pod() {
  jq -n --arg name "demo-$SCENARIO" --arg image "$1" --argjson uid "$2" '{
    apiVersion: "v1", kind: "Pod", metadata: {name: $name, namespace: "demo"},
    spec: {
      automountServiceAccountToken: false,
      securityContext: {runAsUser: $uid, runAsNonRoot: ($uid != 0), seccompProfile: {type: "RuntimeDefault"}},
      containers: [{name: "demo", image: $image,
        securityContext: {allowPrivilegeEscalation: false, capabilities: {drop: ["ALL"]}}}]
    }}'
}

refused() {
  local image="$1" uid="$2" reason="$3" answer
  echo "\$ kubectl create pod demo-$SCENARIO --image=$image (uid $uid)"
  if answer="$(pod "$image" "$uid" | kubectl create --dry-run=server -f - 2>&1)"; then
    echo "ÉCHEC : le pod a été admis" >&2
    return 1
  fi
  echo "$answer"
  grep -qF -- "$reason" <<<"$answer" || { echo "ÉCHEC : refusé, mais pas pour « $reason »" >&2; return 1; }
  echo "OK : refusé comme prévu"
}

shell_detected() {
  local since pod alert
  since="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  pod="$(kubectl -n demo get pods -l app=notes --field-selector status.phase=Running -o jsonpath='{.items[0].metadata.name}')"
  echo "\$ kubectl -n demo exec -it $pod -- sh"
  # La règle Falco exige un terminal : script en fournit un, même lancé hors d'un terminal.
  script -qec "kubectl -n demo exec -it $pod -- sh -c id" /dev/null </dev/null
  for _ in $(seq 1 20); do
    alert="$(kubectl -n falco logs daemonset/falco -c falco --since-time="$since" |
      grep 'A shell was spawned in a container' | grep -F "k8s_pod_name=$pod" | tail -1 || true)"
    [ -z "$alert" ] || { echo "$alert"; echo "OK : Falco a vu le shell"; return 0; }
    sleep 1
  done
  echo "ÉCHEC : aucune alerte Falco pour $pod" >&2
  return 1
}

vex_applied() {
  local image="${IMAGE:-$REPO/notes:latest}" table cve lines
  echo "\$ grype $image --vex security/vex.openvex.json --show-suppressed"
  table="$(grype "$image" --quiet --vex security/vex.openvex.json --show-suppressed)"
  for cve in $(jq -r '.statements[].vulnerability.name' security/vex.openvex.json); do
    lines="$(grep -F "$cve" <<<"$table")" || { echo "ÉCHEC : $cve absente du scan" >&2; return 1; }
    echo "$lines"
    if grep -qvF 'suppressed by VEX' <<<"$lines"; then
      echo "ÉCHEC : $cve reste ouverte sur un paquet" >&2
      return 1
    fi
  done
  echo "OK : CVE écartée, avec sa justification dans security/vex.openvex.json"
}

case "$SCENARIO" in
  unsigned | foreign-signer) refused "$REPO/demo/$SCENARIO:latest" 65532 'image non signée par la CI de devsecops-lab' ;;
  registry) refused docker.io/library/busybox:1.37.0 65532 'Policy allowed-registry failed' ;;
  root) refused "$REPO/notes:latest" 0 'violates PodSecurity "restricted:latest"' ;;
  shell) shell_detected ;;
  vex) vex_applied ;;
  *) echo "scénario inconnu : $SCENARIO" >&2; exit 2 ;;
esac
