---
name: connect-tool
description: Branche un outil externe une seule fois, via son CLI officiel ou un script, puis documente son utilisation dans un skill dédié. À utiliser quand l'utilisateur dit « connecte X », « branche X » ou veut utiliser un service depuis son IA.
---

# Connect Tool : un outil, branché une fois, pour toutes les IA

Principe : l'accès vit sur l'ordinateur (CLI + identifiants locaux), pas dans les connecteurs d'une application. Le mode d'emploi vit dans un skill lu par toutes les IA.

Détecte d'abord le système (Windows, macOS, Linux) et adapte les commandes d'installation.

## Racine
Le Brain est le dossier qui contient `AGENTS.md` et `memory.md` (variable `BRAIN_ROOT` si tu travailles depuis un autre dossier). Ne crée ni mémoire ni secrets ailleurs.

## Étapes

1. **Clarifie le besoin** en une question si nécessaire : quel outil, pour faire quoi (lire, écrire, les deux).

2. **Cherche le CLI officiel** sur le site ou le dépôt de l'éditeur. Exemples : `gh` (GitHub), `stripe`, `vercel`, `supabase`. Vérifie que le paquet vient bien de l'éditeur : un nom ressemblant ne suffit pas.

3. **Sinon, script maison.** S'il n'existe qu'une API :
   - crée `tools/<outil>/<outil>.py` (ou `.mjs`) : une commande par action, sortie JSON, `--help` clair ;
   - le script lit sa clé dans `.secrets/<outil>.env`, jamais en dur dans le code ;
   - commence par la lecture ; n'ajoute l'écriture que si l'utilisateur en a besoin.

4. **Installe.** Montre la commande et demande l'accord avant de la lancer.

5. **Authentifie.**
   - Préfère la connexion intégrée du CLI (`<outil> auth login`).
   - Si une clé d'API est nécessaire : indique où la créer, avec les droits **minimum**, et demande à l'utilisateur de la coller lui-même dans `.secrets/<outil>.env`. Jamais dans le chat, jamais affichée, jamais dans un fichier suivi par Git.

6. **Vérifie** avec une commande en lecture seule. Tant que ça échoue, ne passe pas à la suite.

7. **Écris le skill** `.agents/skills/<outil>-cli/SKILL.md` :

   ```markdown
   ---
   name: <outil>-cli
   description: Utilise <outil> en ligne de commande pour <cas d'usage>. À utiliser quand l'utilisateur parle de <mots déclencheurs>.
   ---
   # <Outil> en CLI
   ## Vérifier l'accès
   ## Commandes courantes   (5 à 10, testées, avec exemple)
   ## Pièges                (pagination, formats de date, limites)
   ## Actions sensibles     (ce qui envoie, publie, paie ou supprime : confirmation avant)
   ## Si ça ne marche plus  (comment se reconnecter)
   ```
   N'y mets que des commandes réellement testées.

8. **Note l'outil** dans `memory.md`, section « Outils branchés » : nom, CLI ou script, date, droits accordés.

9. **Confirme** avec un exemple de phrase que l'utilisateur peut maintenant dire.

## Règles
- Un outil = un skill `<outil>-cli`. S'il existe déjà, mets-le à jour.
- Droits minimum, lecture seule par défaut.
- Rien dans `.secrets/` ne doit apparaître dans une sortie, un journal ou un commit.
