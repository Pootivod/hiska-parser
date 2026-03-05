import os
import sys
from pathlib import Path
import requests

def read_file_text(path: Path) -> str:
    # минимально: читаем как utf-8 с заменой ошибок
    return path.read_text(encoding="utf-8", errors="replace")

def ollama_generate(base_url: str, model: str, prompt: str) -> str:
    r = requests.post(
        f"{base_url}/api/generate",
        json={"model": model, "prompt": prompt, "stream": False},
        timeout=600,
    )
    if r.status_code >= 400:
        raise RuntimeError(f"Ollama HTTP {r.status_code}: {r.text}")
    return r.json().get("response", "")

def main():
    base_url = os.environ.get("OLLAMA_BASE_URL", "http://localhost:11434")
    model = os.environ.get("OLLAMA_MODEL", "llama3.2")

    if len(sys.argv) < 2:
        print("Usage: python app.py <path-to-file>", file=sys.stderr)
        sys.exit(2)

    file_path = Path(sys.argv[1])
    text = read_file_text(file_path)
    
    prompt = (
        "Ты помощник для анализа файлов.\n"
        "Коротко суммируй содержимое и выдели ключевые пункты.\n\n"
        f"TEXT:\n{text}\n"
    )

    out = ollama_generate(base_url, model, prompt)
    print(out)

if __name__ == "__main__":
    main()