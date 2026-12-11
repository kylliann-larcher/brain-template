# Brain : un second cerveau pour ton IA

Ton IA oublie tout d'une conversation à l'autre. Ce dossier lui sert de mémoire : qui tu es, tes tâches, tes projets et ce que vous avez fait ensemble, en simples fichiers texte. Tu peux changer d'IA sans rien perdre.

## Ce qu'il te faut

- [Git](https://git-scm.com)
- Une IA capable de lire et écrire des fichiers sur ton ordinateur : Claude Code, Codex, Cursor ou une autre

## Installation

**1. Fais ta copie privée.** Sur la page GitHub de ce dépôt, clique sur **Use this template → Create a new repository**, choisis **Private**, puis clone ton nouveau dépôt.

> ⚠️ Ne fais pas de « Fork » : le fork d'un dépôt public est public, et tout ce que tu y enverrais (ta mémoire, ton journal) serait visible par tout le monde.

Sans compte GitHub, clone directement et coupe le lien avec le dépôt d'origine :

```bash
git clone https://github.com/kylliann-larcher/brain-template.git brain
cd brain
git remote remove origin
```

**2. Ouvre le dossier avec ton IA** (par exemple dans VS Code avec Claude Code ou Codex).

**3. Dis-lui « Bonjour ».** Elle te pose 5 questions et remplit ta mémoire. Avec Claude Code, elle te propose aussi d'activer la mémoire automatique. C'est prêt.

Si elle ne te pose pas de questions, écris : « Lis AGENTS.md et suis-le ».

## Au quotidien

| Tu dis | Ce qui se passe |
|---|---|
| « Qu'est-ce que j'ai à faire ? » | Elle lit tes tâches et le journal |
| « Crée un projet site vitrine » | Un dossier avec sa fiche de suivi |
| « Fin » ou « dream » | Elle note ce qui a été fait, pour la prochaine fois |
| « Fais-en un skill » | Elle enregistre la méthode pour la refaire seule |
| « Connecte GitHub » | Elle branche l'outil et note comment s'en servir |

## Mémoire automatique, 0 token (Claude Code)

Même si tu oublies de dire « dream », chaque session est notée au journal : tes demandes, les fichiers modifiés, la dernière réponse. Un petit script lit la conversation déjà enregistrée sur ton ordinateur. Aucune IA n'est appelée, donc ça ne coûte rien.

Ton IA te propose de l'activer à la première session. Pour le faire toi-même (il faut Python 3) :

```bash
python scripts/memoire.py --activer    # python3 sous macOS et Linux
```

Elle prend effet à la session suivante. Pour la couper, retire le bloc `hooks` de ton fichier de réglages locaux, dans le dossier `.claude`.

## Les protections incluses (Claude Code)

- Claude te demande confirmation avant un `git push`, la création d'un dépôt GitHub, l'envoi d'un mail, le partage ou la suppression d'un fichier Drive.
- Il ne peut pas ouvrir directement les fichiers de `.secrets/`.
- Sa mémoire interne est désactivée : tout reste dans tes fichiers, lisibles par n'importe quelle IA.

Tu peux modifier ces règles dans `.claude/settings.json`.

## Ce qu'il y a dedans

| Chemin | Rôle |
|---|---|
| `AGENTS.md` | Les consignes que ton IA suit. Modifie-les comme tu veux |
| `memory.md` | Les faits durables sur toi |
| `notes/` | Journal, tâches, idées |
| `projects/` | Un dossier par projet |
| `.agents/skills/` | Les compétences : `dream`, `skill-manager`, `connect-tool` |
| `scripts/memoire.py` | La mémoire automatique |
| `.secrets/` | Tes clés d'accès, jamais envoyées sur GitHub (créé au besoin) |

## En option, sous Windows

**Utiliser tes skills depuis n'importe quel autre dossier :**

```powershell
powershell -ExecutionPolicy Bypass -File scripts\install.ps1
```

**Vérifier que tout va bien :**

```powershell
powershell -ExecutionPolicy Bypass -File scripts\doctor.ps1 -Brief
```

Sous macOS et Linux, tout le reste fonctionne : seuls ces scripts PowerShell sont propres à Windows.

## Confidentialité

Ta copie va contenir ta vie : garde le dépôt **privé**, et n'écris jamais un mot de passe ou une clé ailleurs que dans `.secrets/`.

## Origine

Méthode inspirée de [Melvynx](https://youtu.be/7UkGOfNMfLI).
