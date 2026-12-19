#!/usr/bin/env bash
# Contrôle ce que la documentation affirme ; joue tous les contrôles et sort en 1 si un seul échoue.
set -uo pipefail

failed=0
check() {
  local label="$1" output
  shift
  if output="$("$@" 2>&1)"; then
    printf 'OK    %s\n' "$label"
  else
    printf 'ÉCHEC %s\n%s\n' "$label" "$output"
    failed=1
  fi
}

policies_ready() {
  kubectl wait --for=jsonpath='{.status.conditionStatus.ready}'=true --timeout=10s \
    imagevalidatingpolicy/signed-images validatingpolicy/allowed-registry
}

running_by_digest() {
  local image
  image="$(kubectl -n demo get pods -l app=notes --field-selector status.phase=Running -o jsonpath='{.items[0].spec.containers[0].image}')"
  [[ "$image" == ghcr.io/naqa92-portfolio-projects/devsecops-lab/notes:*@sha256:* ]] || { echo "image : $image"; return 1; }
}

check 'policies Kyverno prêtes' policies_ready
check 'application en service, image figée par digest' running_by_digest
check 'image non signée refusée' ./scripts/demo.sh unsigned
check 'image signée par un tiers refusée' ./scripts/demo.sh foreign-signer
check 'image hors GHCR refusée' ./scripts/demo.sh registry
check 'pod en root refusé' ./scripts/demo.sh root
check 'shell détecté par Falco' ./scripts/demo.sh shell
check 'CVE écartée par le VEX' ./scripts/demo.sh vex
check 'documentation construite sans avertissement' uv run --locked --only-group docs mkdocs build --strict --quiet
exit "$failed"
