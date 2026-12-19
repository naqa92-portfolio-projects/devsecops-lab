# Traiter une CVE

L'image part de `python:3.15-slim`, une base Debian. Grype y trouve plus d'une centaine de correspondances, dont la plupart n'ont pas de correctif publié. Les traiter toutes de la même façon rendrait le contrôle inutilisable.

## La règle

| Cas | Ce que fait la CI |
|---|---|
| CVE haute ou critique **avec** correctif | elle échoue : il suffit de mettre à jour |
| CVE sans correctif, ou moins grave | elle la signale dans l'onglet Security et le résumé du job |
| CVE qui ne concerne pas l'image | elle l'écarte, si une déclaration VEX le justifie |

Le Dockerfile applique les mises à jour Debian à chaque build, ce qui règle la plupart des cas de la première ligne.

## Écarter une CVE

Une règle d'exclusion dans la configuration du scanner dit *quoi* ignorer, jamais *pourquoi*. [OpenVEX](https://openvex.dev) est un format standard qui porte les deux. `security/vex.openvex.json` en contient une déclaration :

| Champ | Valeur |
|---|---|
| CVE | `CVE-2011-3374`, dans `apt` |
| Produit | l'image `notes`, paquets `apt` et `libapt-pkg7.0` |
| Statut | `not_affected` |
| Justification | `vulnerable_code_not_present` : la faille est dans `apt-key`, qu'apt 3 ne livre plus |

L'affirmation se vérifie : l'image ne contient pas de fichier `apt-key`. La déclaration passe en pull request comme du code, avec un auteur, une date et un relecteur.

```bash
devbox run -- task demo:vex
```

Grype affiche alors la CVE avec la mention `suppressed by VEX`. Elle reste visible dans le résumé du job, mais ne remonte plus dans l'onglet Security.
