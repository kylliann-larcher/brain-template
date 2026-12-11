"""Range les sessions Claude fermées sans dépenser un seul token.

Pour chaque référence de notes/pending/, lit le transcript sur le disque, ajoute au
journal une courte entrée pour ce qui n'y est pas encore (demandes, fichiers
modifiés, dernière réponse), puis archive la référence. Aucun appel à une IA.

Activer (Claude Code)   : python scripts/memoire.py --activer
Essai sans rien écrire  : python scripts/memoire.py --dry-run
Windows, macOS et Linux ; Python 3.8 ou plus, aucune dépendance.
"""
import argparse
import json
import re
import sys
from datetime import datetime, timedelta
from pathlib import Path

EDIT_TOOLS = {"Edit", "Write", "NotebookEdit"}
ENTRY = re.compile(r"^## (\d{2}):(\d{2}) .*\[session: ([^\]]+)\]", re.M)
INJECTED = re.compile(
    r"<(ide_[a-z_]+|system-reminder|command-[a-z]+|local-command-[a-z]+|task-notification)\b[^>]*>.*?</\1>",
    re.S,
)
SECRET = re.compile(
    r"ghp_\w{20,}|github_pat_\w{20,}|sk-[\w-]{16,}|AIza[\w-]{30,}|eyJ[\w-]{20,}\.[\w-]+\.[\w-]+"
    r"|(?i:(?:api[_ -]?key|token|password|mot de passe|secret)\s*[:=]\s*)\S+"
)


def short(text, limit):
    text = SECRET.sub("[masqué]", " ".join(text.split()))
    return text if len(text) <= limit else text[: limit - 1].rstrip() + "…"


def user_text(content):
    """Ce que la personne a tapé, sans les blocs ajoutés par l'application."""
    if isinstance(content, str):
        blocks = [content]
    else:
        blocks = [b.get("text", "") for b in content or [] if isinstance(b, dict) and b.get("type") == "text"]
    kept = []
    for block in blocks:
        block = INJECTED.sub("", block).strip()
        if block and not block.startswith(("[Request interrupted", "Base directory for this skill", "Skill /")):
            kept.append(block)
    return " ".join(kept)


def read_transcript(path):
    """Liste de (heure locale, type, valeur)."""
    events = []
    with open(path, encoding="utf-8", errors="replace") as handle:
        for line in handle:
            try:
                data = json.loads(line)
                if data.get("type") not in ("user", "assistant"):
                    continue
                if data.get("isMeta") or data.get("isSidechain") or data.get("isCompactSummary"):
                    continue
                when = datetime.fromisoformat(data["timestamp"].replace("Z", "+00:00"))
                when = when.astimezone().replace(tzinfo=None)
                content = data["message"]["content"]
            except (ValueError, KeyError, TypeError, AttributeError):
                continue
            if data["type"] == "user":
                text = user_text(content)
                if text:
                    events.append((when, "demande", text))
                continue
            for block in content if isinstance(content, list) else []:
                if block.get("type") == "text" and block.get("text", "").strip():
                    events.append((when, "reponse", block["text"]))
                elif block.get("type") == "tool_use" and block.get("name") in EDIT_TOOLS:
                    target = block.get("input", {}).get("file_path")
                    if target:
                        events.append((when, "fichier", target))
    return events


def last_noted(root, session_id):
    """Heure de la dernière entrée de journal de cette session, ou None."""
    latest = None
    for journal in (root / "notes" / "journal").glob("????-??-??.md"):
        for hour, minute, found in ENTRY.findall(journal.read_text(encoding="utf-8-sig")):
            if found.strip() == session_id:
                when = datetime.strptime(f"{journal.stem} {hour}:{minute}", "%Y-%m-%d %H:%M")
                latest = max(latest or when, when)
    return latest


def build_entry(root, session_id, events):
    """(date, texte) pour ce qui n'est pas encore au journal, ou None."""
    noted = last_noted(root, session_id)
    if noted:
        # Les heures du journal sont à la minute près.
        events = [e for e in events if e[0] >= noted + timedelta(minutes=1)]
    requests = [value for _, kind, value in events if kind == "demande"]
    files = []
    for _, kind, value in events:
        if kind != "fichier":
            continue
        try:
            name = Path(value).resolve().relative_to(root).as_posix()
        except (ValueError, OSError):
            continue  # hors du Brain : fichiers temporaires, autres dépôts
        if name not in files and not name.startswith("notes/journal/"):
            files.append(name)
    if not requests or (not files and len(" ".join(requests)) < 20):
        return None
    end = events[-1][0]
    lines = [f"## {end:%H:%M} — auto — {short(requests[0], 60)} [session: {session_id}]"]
    asked = " ; ".join(f"« {short(r, 90)} »" for r in requests[-4:])
    more = f" (et {len(requests) - 4} avant)" if len(requests) > 4 else ""
    lines.append(f"- Demandes : {asked}{more}")
    if files:
        more = f" (+{len(files) - 6})" if len(files) > 6 else ""
        lines.append(f"- Fichiers : {', '.join(files[:6])}{more}")
    answers = [value for _, kind, value in events if kind == "reponse"]
    if answers:
        lines.append(f"- Dernière réponse : {short(answers[-1], 220)}")
    return f"{end:%Y-%m-%d}", "\n".join(lines) + "\n"


def process(root, dry_run):
    done = added = 0
    for pointer in sorted((root / "notes" / "pending").glob("*.md")):
        try:
            text = pointer.read_text(encoding="utf-8-sig")
            reference = json.loads(text[text.index("{") :])
            events = read_transcript(reference["transcript_path"])
            entry = build_entry(root, reference["session_id"], events)
        except (OSError, ValueError, KeyError):
            continue  # transcript illisible : la référence reste dans notes/pending
        if dry_run:
            print(entry[1] if entry else f"(rien à ajouter : {reference['session_id']})\n")
            continue
        if entry:
            day, block = entry
            journal = root / "notes" / "journal" / f"{day}.md"
            journal.parent.mkdir(parents=True, exist_ok=True)
            header = "" if journal.exists() else f"# {day}\n"
            with open(journal, "a", encoding="utf-8", newline="\n") as handle:
                handle.write(f"{header}\n{block}")
            added += 1
        archive = root / "archive" / "sessions" / "pending"
        archive.mkdir(parents=True, exist_ok=True)
        target = archive / pointer.name
        if target.exists():
            target = archive / f"{pointer.stem}-{datetime.now():%Y%m%d%H%M%S%f}.md"
        pointer.rename(target)
        done += 1
    return done, added


def note(root):
    """Fin de session : retient quel transcript lire au prochain démarrage."""
    data = json.loads(sys.stdin.buffer.read().decode("utf-8-sig"))
    reference = {"session_id": data["session_id"], "transcript_path": data["transcript_path"]}
    queue = root / "notes" / "pending"
    queue.mkdir(parents=True, exist_ok=True)
    name = re.sub(r"[^A-Za-z0-9_-]", "_", reference["session_id"])[:64]
    body = "# Session à ranger\n\n" + json.dumps(reference, indent=2) + "\n"
    (queue / f"{name}.md").write_text(body, encoding="utf-8")


def activate(root):
    """Ajoute les deux hooks aux réglages locaux, sans toucher au reste."""
    path = root / ".claude" / "settings.local.json"
    settings = json.loads(path.read_text(encoding="utf-8-sig")) if path.exists() else {}
    hooks = settings.setdefault("hooks", {})
    script = "${CLAUDE_PROJECT_DIR}/scripts/memoire.py"
    for event, extra, timeout in (("SessionStart", [], 20), ("SessionEnd", ["--note"], 10)):
        groups = hooks.setdefault(event, [])
        if "memoire.py" in json.dumps(groups):
            continue
        command = {"type": "command", "command": sys.executable,
                   "args": ["-I", script, *extra], "timeout": timeout}
        groups.append({"hooks": [command]})
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(settings, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent)
    parser.add_argument("--activer", action="store_true", help="active la mémoire automatique dans Claude Code")
    parser.add_argument("--note", action="store_true", help="appelé par Claude Code en fin de session")
    parser.add_argument("--dry-run", action="store_true", help="affiche sans rien écrire")
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8")
    root = args.root.resolve()
    if args.activer:
        activate(root)
        print("Mémoire automatique activée. Elle prend effet à la prochaine session.")
        return
    try:
        if args.note:
            note(root)
            return
        done, added = process(root, args.dry_run)
        if done:
            print(f"Mémoire : {done} session(s) rangée(s) sans IA, {added} ajoutée(s) au journal.")
        left = len(list((root / "notes" / "pending").glob("*.md")))
        if left and not args.dry_run:
            print(f"{left} session(s) illisible(s) dans notes/pending : à traiter avec dream.")
    except Exception as error:  # une session ne doit jamais échouer à cause de la mémoire
        print(f"Mémoire automatique en échec : {type(error).__name__}.")


if __name__ == "__main__":
    main()
