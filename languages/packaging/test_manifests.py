#!/usr/bin/env python3
"""Validate syntax of package files, Docker Compose, GitHub Action, and Home Assistant configs."""
import json
import subprocess
import sys
from pathlib import Path


def main():
    repo = Path(__file__).resolve().parent.parent

    # 1. JSON files
    for rel in [
        "php/composer.json",
        "mcp-server/example/claude_desktop_config.json",
    ]:
        data = json.loads((repo / rel).read_text(encoding="utf-8"))
        assert isinstance(data, dict) and data, f"invalid JSON: {rel}"

    # 2. Shell scripts syntax (sh -n)
    for rel in [
        "engine/sync.sh",
        "c/cross-build.sh",
        "c/test/check_symbols.sh",
        "docker/build-musl.sh",
        "elixir/prepare-publish.sh",
        "go/build-wasm.sh",
        "nvda/build-addon.sh",
        "rust/prepare-publish.sh",
        "server/example/curl.sh",
        "speech-dispatcher/cross-build-linux.sh",
        "speech-dispatcher/example/demo.sh",
        "scripts/verify-repo.sh",
    ]:
        subprocess.run(["bash", "-n", str(repo / rel)], check=True)

    # 3. YAML files (basic structural check or PyYAML if installed)
    yaml_files = [
        "docker/docker-compose.yml",
        "../integrations/home-assistant/kanti_tts/config.yaml",
        "../integrations/home-assistant/repository.yaml",
        "github-action/action.yml",
        "github-action/example/workflow.yml",
    ]
    try:
        import yaml  # type: ignore
        for rel in yaml_files:
            doc = yaml.safe_load((repo / rel).read_text(encoding="utf-8"))
            assert isinstance(doc, dict) and doc, f"empty YAML: {rel}"
        yaml_mode = "PyYAML"
    except ImportError:
        for rel in yaml_files:
            text = (repo / rel).read_text(encoding="utf-8")
            assert ":" in text and "\t" not in text, f"tab or invalid YAML: {rel}"
        yaml_mode = "structural"

    print(f"packaging-check: JSON, bash -n, and YAML ({yaml_mode}) all passed")


if __name__ == "__main__":
    main()
