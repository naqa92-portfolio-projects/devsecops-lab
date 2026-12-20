# Contournements

Un contournement par entrée : cause en amont, où il vit, condition de sortie.

## Semgrep ignore les deux workflows copiés de ci-workflows

- **Cause** : la règle `github-actions-mutable-action-tag` prend `uses: $/…` pour une action non épinglée. Cette forme vise un fichier du même commit, il n'y a pas de SHA à fixer.
- **Où** : `--exclude` de `secrets-scan.yml` et `lint-python.yml` dans la tâche `scan:code` de `Taskfile.yaml`. Leurs actions tierces sont épinglées par SHA dans ci-workflows ; Checkov et zizmor (au pre-commit) lisent toujours ces fichiers.
- **Upstream** : [semgrep/semgrep-rules#4117](https://github.com/semgrep/semgrep-rules/issues/4117), correctif proposé dans [#4042](https://github.com/semgrep/semgrep-rules/pull/4042).
- **Sortie** : le correctif est fusionné et publié dans le registre Semgrep ; retirer les deux `--exclude` et relancer `task scan:code`.
