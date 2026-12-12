"""Gemma .litertlm fayllarini yopiq HF repolardan Ustozning ochiq `malika-lite` repo'siga ko'chiradi.

GitHub Actions'da ishlaydi (tez internet). HF_TOKEN env'dan olinadi: yozish huquqli va
manba repolarning Gemma litsenziyasi qabul qilingan akkauntniki bo'lishi kerak.

    python scripts/mirror_malika_lite.py --dest <user>/malika-lite [--dry-run]
"""
import argparse
import hashlib
import os
import sys
from pathlib import Path

SOURCES = [
    ("litert-community/Gemma3-1B-IT", "gemma3-1b-it-int4.litertlm", "Malika Lite (Gemma 3 1B asosida)"),
    ("google/gemma-3n-E2B-it-litert-lm", "gemma-3n-E2B-it-int4.litertlm", "Malika Pro (Gemma 3n E2B asosida)"),
]

NOTICE = "Gemma is provided under and subject to the Gemma Terms of Use found at ai.google.dev/gemma/terms\n"

LICENSE = """Gemma Terms of Use

The model files in this repository are copies of Google's Gemma models, redistributed
unmodified. Their use is governed by the Gemma Terms of Use:
https://ai.google.dev/gemma/terms

Use is also subject to the Gemma Prohibited Use Policy:
https://ai.google.dev/gemma/prohibited_use_policy

By downloading or using these files you agree to those terms.
"""


def readme(rows):
    lines = [
        "---",
        "license: gemma",
        "---",
        "# Malika Lite / Malika Pro — Gemma asosida",
        "",
        "Malika AI ilovasi uchun internetsiz modellar. Fayllar Google Gemma modellarining o'zgartirilmagan nusxasi.",
        "Foydalanish [Gemma Terms of Use](https://ai.google.dev/gemma/terms) va",
        "[Prohibited Use Policy](https://ai.google.dev/gemma/prohibited_use_policy) ga bo'ysunadi.",
        "",
        "| Model | Fayl | Bytes | SHA-256 |",
        "|---|---|---|---|",
    ]
    lines += [f"| {title} | `{name}` | {size} | `{sha}` |" for title, name, size, sha in rows]
    return "\n".join(lines) + "\n"


def sha256_of(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def main(argv=None):
    p = argparse.ArgumentParser()
    p.add_argument("--dest", required=True, help="<hf_user>/malika-lite")
    p.add_argument("--dry-run", action="store_true")
    a = p.parse_args(argv)

    plan = [f for _, f, _ in SOURCES] + ["LICENSE", "NOTICE", "README.md"]
    if a.dry_run:
        print(f"Reja ({a.dest}):")
        for repo, name, title in SOURCES:
            print(f"  {repo}/{name} -> {a.dest}/{name}  [{title}]")
        for name in plan[len(SOURCES):]:
            print(f"  yozish: {a.dest}/{name}")
        return 0

    token = os.environ.get("HF_TOKEN")
    if not token:
        print("HF_TOKEN topilmadi", file=sys.stderr)
        return 2

    from huggingface_hub import HfApi, hf_hub_download

    api = HfApi(token=token)
    api.create_repo(a.dest, repo_type="model", private=False, exist_ok=True)
    rows = []
    for repo, name, title in SOURCES:
        local = hf_hub_download(repo, name, token=token)
        size, sha = Path(local).stat().st_size, sha256_of(local)
        print(f"{name}: {size} bytes, sha256 {sha}", flush=True)
        api.upload_file(path_or_fileobj=local, path_in_repo=name, repo_id=a.dest,
                        commit_message=f"{name} (Gemma)")
        rows.append((title, name, size, sha))
        Path(local).unlink(missing_ok=True)

    for name, text in (("LICENSE", LICENSE), ("NOTICE", NOTICE), ("README.md", readme(rows))):
        api.upload_file(path_or_fileobj=text.encode(), path_in_repo=name, repo_id=a.dest,
                        commit_message=name)

    summary = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary:
        with open(summary, "a", encoding="utf-8") as s:
            s.write("| Fayl | Bytes | SHA-256 |\n|---|---|---|\n")
            for _, name, size, sha in rows:
                s.write(f"| {name} | {size} | {sha} |\n")
    print(f"Tayyor: https://huggingface.co/{a.dest}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
