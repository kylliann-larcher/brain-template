---
name: skill-manager
description: Crée, met à jour, liste ou archive les skills du Brain. À utiliser quand l'utilisateur dit « fais-en un skill », « transforme ça en skill », « améliore le skill X », « quels skills j'ai », ou quand la même procédure vient d'être faite pour la deuxième fois.
---

# Skill Manager : transformer ce qui a marché en compétence

Un skill est une procédure qu'une IA peut refaire seule. On le crée **après** avoir réussi la tâche une fois, pas avant.

## Racine
Le Brain est le dossier qui contient `AGENTS.md` et `memory.md` (variable `BRAIN_ROOT` si tu travailles depuis un autre dossier). Tous les chemins partent de là.

## Créer un skill à partir de la session
1. Relis ce qui vient d'être fait : étapes dans l'ordre, fichiers lus, commandes utilisées, corrections demandées par l'utilisateur.
2. Choisis un nom en minuscules avec tirets (`newsletter-hebdo`). Vérifie qu'il n'existe pas déjà dans `.agents/skills/`.
3. Écris `.agents/skills/<nom>/SKILL.md` :

   ```markdown
   ---
   name: <nom>
   description: <ce que fait le skill>. À utiliser quand <situations et phrases déclencheuses>.
   ---
   # <Titre>
   ## Entrées      (ce qu'il faut lire ou demander avant de commencer)
   ## Étapes       (numérotées, concrètes, avec chemins et commandes)
   ## Résultat     (ce qui doit exister à la fin, et où)
   ## Règles       (ce que l'utilisateur a corrigé ; confirmations nécessaires)
   ```
4. La `description` décide quand le skill se déclenche : dis ce qu'il fait **et** quand l'utiliser, avec les mots que l'utilisateur emploie vraiment.
5. Fichiers annexes (modèle, script, exemple) dans le même dossier ; cite-les par chemin relatif.
6. Sous Windows, si les skills sont reliés au profil utilisateur, relance `scripts/install.ps1`. Un conflit est à signaler, jamais à écraser.
7. Propose de tester le skill sur un cas réel.

## Mettre à jour
Quand l'utilisateur corrige le résultat d'un skill, propose d'ajouter la correction dans sa section « Règles ». Modifie le fichier existant, ne crée pas de doublon.

## Lister
Lis le `name` et la `description` de chaque `.agents/skills/*/SKILL.md` et affiche un tableau.

## Archiver
Déplace le dossier du skill dans `archive/skills/`. S'il avait été relié au profil utilisateur, signale le lien devenu inutile et demande avant de le retirer. Ne supprime jamais la cible d'un lien.

## Règles
- Format portable : uniquement `name` et `description` dans l'en-tête, pour que toutes les IA le lisent.
- Moins de 150 lignes par SKILL.md. Aucun secret.
- Les skills du Brain vivent dans `.agents/skills/`.
