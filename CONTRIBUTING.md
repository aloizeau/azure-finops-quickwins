# Contribuer à Azure FinOps Quick Wins

Toutes les contributions sont les bienvenues : nouvelles requêtes KQL, scripts d'automatisation, corrections, traductions, retours d'expérience.

## Comment contribuer

1. **Fork** le repository.
2. Créer une **branche** descriptive : `feat/orphan-route-tables-kql`, `fix/auto-shutdown-timezone-bug`, `docs/clarify-ahb-eligibility`.
3. **Commit** avec un message clair (style Conventional Commits recommandé : `feat:`, `fix:`, `docs:`, `chore:`).
4. Ouvrir une **Pull Request** vers `main` avec :
   - Une description du problème ou de l'amélioration
   - Pour une requête KQL : un exemple de résultat anonymisé
   - Pour un script : la commande de test exécutée

## Conventions

### Requêtes KQL (`kql/`)

- **Une requête = un fichier `.kql`** avec en-tête de commentaires :
  ```kql
  // Description : Ce que fait la requête (1 ligne)
  // Scope : Resource Graph / Log Analytics / Cost Management
  // Auteur : @yourgithub
  // Inspirée de : <lien si applicable>
  ```
- Utiliser `=~` pour la comparaison de types insensible à la casse.
- Préférer `project` avec des champs nommés explicites.
- Inclure une estimation de coût quand pertinent (`costEstimateMonthly`).

### Scripts Bash / PowerShell

- **Bash** (`scripts/az-cli/`) : compatible Linux / macOS / WSL. Shebang `#!/usr/bin/env bash`, `set -euo pipefail`.
- **PowerShell** (`scripts/powershell/`) : compatible PowerShell 7+. Utiliser le module `Az` officiel.
- Tous les scripts doivent :
  - Avoir une aide (`--help` / `Get-Help`)
  - Supporter un mode `--dry-run` ou `-WhatIf` pour les opérations destructives
  - Logger clairement avant suppression / modification

### Bicep / ARM

- Préférer **Bicep**. Convention de nommage des paramètres : `camelCase`.
- Inclure un fichier `README.md` par module.

### Documentation (`docs/`)

- Markdown, en français principalement (anglais accepté en complément).
- Référencer la documentation officielle Microsoft Learn pour les concepts.
- Inclure les chiffres d'économies réalistes et leurs limites.

## Avant d'envoyer

- [ ] La requête / le script tourne sans erreur sur un tenant de test
- [ ] Aucune donnée sensible (IDs réels, secrets, IPs) dans les exemples
- [ ] Lien vers la doc Microsoft correspondante quand applicable
- [ ] Tableau d'économies typiques mentionné dans le README de la section

## Questions ?

Ouvrir une issue ou contacter [@aloizeau](https://github.com/aloizeau) sur GitHub.
