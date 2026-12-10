---
name: dream
description: Range une session du Brain - complète le journal, puis met à jour les todos, les projets touchés et, si besoin, la mémoire. À utiliser en fin de session ou sur demande de sauvegarde, et au démarrage si notes/pending/ contient des sessions à traiter.
---

# Dream : ranger la session

Le but : qu'une IA, demain, sache ce qui s'est passé sans avoir accès à cette conversation.

## Racine
Le Brain est le dossier qui contient `AGENTS.md` et `memory.md` (variable `BRAIN_ROOT` si tu travailles depuis un autre dossier). Tous les chemins partent de là.

## Étapes

1. **Sources.** La session elle-même. Pour une entrée de `notes/pending/` : le journal et les fiches déjà à jour, puis le transcript seulement s'il est accessible et nécessaire. Sans source exploitable, garde l'entrée et note le blocage ; n'invente aucun fait.

2. **Journal.** Vérifie que chaque tâche terminée a son entrée dans `notes/journal/AAAA-MM-JJ.md` (crée le fichier avec `# AAAA-MM-JJ` s'il manque) :

   ```markdown
   ## HH:MM — <nom de l'IA> — <titre court>
   - Fait : …
   - Décisions : …
   - Fichiers : chemins créés ou modifiés
   - À suivre : …
   ```
   Des faits, pas un récit : 3 à 8 lignes. Si rien d'utile ne s'est passé, une seule ligne et arrête-toi.

3. **Todos.** Dans `notes/todos.md`, coche ce qui est fait et déplace-le sous « Fait » avec la date ; ajoute les tâches acceptées. Les simples suggestions restent dans le compte rendu.

4. **Projets touchés.** Dans `projects/<nom>/about.md` : « État actuel », « Prochaines étapes » et une ligne datée dans « Journal ». Nouveau projet : copie `projects/_template/`. Idées non traitées : une ligne datée dans `notes/ideas.md`.

5. **Mémoire, seulement si nécessaire.** Touche à `memory.md` uniquement pour ce qui restera vrai dans un mois : préférence, décision, outil branché, personne récurrente. Modifie la ligne existante plutôt que d'en ajouter une qui la contredit. Au-delà de 150 lignes, condense.

6. **Ranger.** Déplace les entrées de `notes/pending/` traitées dans `archive/sessions/` et les passations terminées dans `archive/passations/`. Ne supprime rien.

7. **Git.** Commit local seulement si demandé, ou si `memory.md` indique « Commit automatique après dream : oui ». Aucun push sans autorisation explicite.

8. **Résume** en 2 ou 3 lignes ce qui a été enregistré.

## Règles
- Jamais de secret (clé, token, mot de passe) dans le journal ou la mémoire.
- Ne réécris pas les entrées de journal existantes : ajoute à la suite.
