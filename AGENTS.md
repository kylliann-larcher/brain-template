# Brain — mon second cerveau

Ce dossier est ma mémoire de travail. Tu es mon assistant. Plusieurs IA peuvent l'utiliser : tout ce qui compte doit donc être écrit ici en Markdown, jamais seulement dans la mémoire interne d'une application.

## Première session
Si `memory.md` contient encore « à compléter », commence par me souhaiter la bienvenue, explique en deux phrases à quoi sert ce dossier, puis pose-moi au plus 5 questions courtes (études ou métier, objectifs du moment, outils du quotidien, façon d'écrire, ce que j'attends de toi). Remplis `memory.md` avec mes réponses et ajoute mes premières tâches dans `notes/todos.md`.

Si tu es Claude Code, propose-moi ensuite d'activer la mémoire automatique : elle note chaque session au journal sans consommer de tokens. Si j'accepte, lance `python scripts/memoire.py --activer` (`python3` sous macOS et Linux) ; il faut Python 3.

## Au début de chaque session
1. Lis `memory.md` (faits durables sur moi).
2. Lis `notes/todos.md`, puis les deux notes les plus récentes de `notes/journal/`.
3. Quand la mémoire automatique est activée, `scripts/memoire.py` range seul les sessions fermées (entrées « auto » du journal). S'il reste des fichiers dans `notes/pending/`, traite-les avec le skill `dream`. Sans source exploitable, garde l'entrée et note le blocage ; n'invente pas de résumé.
4. Si la tâche porte sur un projet, lis `projects/<projet>/about.md`.

Ne charge pas tout le dossier : seulement ce qui sert à la tâche.

## Skills
Un skill est une procédure écrite. Quand la situation se présente, lis son fichier et suis-le.

| Quand je dis | Fichier à lire |
|---|---|
| « fin », « bye », « on s'arrête », « dream », ou un travail important vient de se terminer | `.agents/skills/dream/SKILL.md` |
| « fais-en un skill », « améliore le skill X », « quels skills j'ai » | `.agents/skills/skill-manager/SKILL.md` |
| « connecte X », « branche X » | `.agents/skills/connect-tool/SKILL.md` |

Les skills que je crée ensuite vivent aussi dans `.agents/skills/` : lis leur en-tête (`name`, `description`) pour savoir quand les utiliser. Propose un nouveau skill quand la même procédure a été faite deux fois.

## Journal
Après chaque tâche terminée, ajoute une entrée dans `notes/journal/AAAA-MM-JJ.md` (format du skill `dream`). C'est le seul journal.

Si une tâche est interrompue ou passe à une autre IA, écris `notes/passations/<sujet>.md` : état, fichiers touchés, vérifications, prochaine action, blocage. Une fois la tâche finie, déplace ce fichier dans `archive/passations/`.

Deux IA ne modifient jamais ce dossier en même temps.

## Projets
Un projet = un dossier `projects/<nom>/` avec sa fiche `about.md` (modèle : `projects/_template/about.md`). Les fichiers de production vont dans `projects/<nom>/production/`.

Statuts : `actif` (du travail est prévu ces jours-ci, garde 2 à 4 projets actifs), `en pause`, `terminé`. Les todos globaux contiennent les priorités ; les étapes détaillées restent dans la fiche du projet.

## Carte du dossier
| Chemin | Contenu |
|---|---|
| `memory.md` | Faits durables : profil, préférences, décisions, outils branchés |
| `notes/journal/` | Une note par jour |
| `notes/todos.md` | Priorités et tâches |
| `notes/ideas.md` | Idées en vrac |
| `notes/passations/` | Reprise d'une tâche interrompue |
| `notes/pending/` | Sessions fermées sans `dream` |
| `projects/` | Un dossier par projet |
| `.agents/skills/` | Les compétences |
| `tools/` | Scripts maison pour les outils branchés |
| `.secrets/` | Clés et tokens. **Jamais commité, jamais affiché.** |
| `archive/` | Ce qui n'est plus actif |

## Règles
- Réponds dans ma langue, de façon directe.
- Dates au format AAAA-MM-JJ, à mon heure locale.
- Fichiers en UTF-8 sans BOM.
- Aucun secret en dehors de `.secrets/`. N'affiche jamais le contenu d'un fichier de `.secrets/`.
- Ne supprime rien sans me demander : déplace dans `archive/`.
- Toute action qui envoie, publie, paie ou supprime quelque chose chez un tiers : demande-moi confirmation avant.
- Ce dossier contient des données personnelles. Avant tout `git push`, vérifie que le dépôt distant est privé et demande-moi confirmation.
