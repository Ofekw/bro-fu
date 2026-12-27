"""Sets up a model that can listen, on a linux bench computer, and asks it about recordings.

    python lab/listen_there.py OUT/heard.json CLIPS lab/ask/NAME.json [--model=omni7] [--only=SET,SET]

NAME.json is a list of sets:
    {"name": "animals", "ask": "Which animal is this?", "choices": {"goat": "a goat", ...}, "clips": {"call_goat_1": "goat", ...}}
    {"name": "words", "ask": "Describe what you hear.", "tokens": 60, "clips": ["call_goat_1", ...]}
A clip's value is the right answer, or "" when nobody knows it. A clip can also be "a+b": two recordings, one after the other.
Every choice is asked once in every place of the list, because such models like some letters better than others.
It's a model's opinion. It helps the judges, who can't hear either; what sounds good is for people to say."""
import base64
import io
import json
import math
import re
import shutil
import subprocess
import sys
import tarfile
import time
import urllib.request
from collections import defaultdict
from pathlib import Path

import numpy as np
import soundfile as sf

PROGRAM = "https://github.com/ggml-org/llama.cpp/releases/download/b13729/llama-b13729-bin-ubuntu-x64.tar.gz"
MODELS = {
    "omni7": ("ggml-org/Qwen2.5-Omni-7B-GGUF", "Qwen2.5-Omni-7B-Q8_0.gguf", "mmproj-Qwen2.5-Omni-7B-Q8_0.gguf"),
    "omni7s": ("ggml-org/Qwen2.5-Omni-7B-GGUF", "Qwen2.5-Omni-7B-Q4_K_M.gguf", "mmproj-Qwen2.5-Omni-7B-Q8_0.gguf"),
    "caption": ("mradermacher/Qwen3-Omni-30B-A3B-Captioner-GGUF", "Qwen3-Omni-30B-A3B-Captioner.Q3_K_S.gguf", "Qwen3-Omni-30B-A3B-Captioner.mmproj-Q8_0.gguf"),
    "caption2": ("mradermacher/Qwen3-Omni-30B-A3B-Captioner-GGUF", "Qwen3-Omni-30B-A3B-Captioner.Q2_K.gguf", "Qwen3-Omni-30B-A3B-Captioner.mmproj-Q8_0.gguf"),
}
LETTERS = "ABCDEFGHIJ"
flags = dict(a[2:].split("=", 1) for a in sys.argv[1:] if a.startswith("--"))
out, clips, plan = (Path(a) for a in sys.argv[1:] if not a.startswith("--"))
sets = json.loads(plan.read_text(encoding="utf-8"))
if "only" in flags:
    sets = [s for s in sets if s["name"] in flags["only"].split(",")]


def say(*words):
    print(*words, flush=True)


def fetch(url, to):
    if not to.exists():
        began = time.time()
        subprocess.run(["curl", "-sSfL", "--retry", "4", "-o", str(to), url], check=True)
        say(f"{to.name}: {to.stat().st_size / 1e9:.2f} GB in {time.time() - began:.0f} s")
    return to


def ready():
    """The server, once it answers."""
    home = max((Path(p) for p in ("/mnt", "/tmp")), key=lambda p: shutil.disk_usage(p).free if p.exists() else 0)
    if home == Path("/mnt"):
        subprocess.run(["sudo", "mkdir", "-p", "/mnt/listen"], check=True)
        subprocess.run(["sudo", "chmod", "777", "/mnt/listen"], check=True)
        home = home / "listen"
    say("free disk:", {p: f"{shutil.disk_usage(p).free / 1e9:.0f} GB" for p in ("/", "/mnt", "/tmp") if Path(p).exists()}, "using", home)
    say(subprocess.run("nproc; free -g | sed -n 2p; grep -m1 'model name' /proc/cpuinfo", shell=True, capture_output=True, text=True).stdout.strip())
    with tarfile.open(fetch(PROGRAM, home / "llama.tar.gz")) as tar:
        tar.extractall(home / "llama", filter="data")
    server = next((home / "llama").rglob("llama-server"))
    repo, model, ear = MODELS[flags.get("model", "omni7")]
    model, ear = (fetch(f"https://huggingface.co/{repo}/resolve/main/{name}", home / name) for name in (model, ear))
    log = open(out.with_suffix(".server.txt"), "w")
    run = subprocess.Popen([str(server), "-m", str(model), "--mmproj", str(ear), "-c", "8192", "-np", "1", "-t", "4", "--port", "8123", "--jinja", "--no-warmup"], stdout=log, stderr=log)
    began = time.time()
    while time.time() - began < 600:
        if run.poll() is not None:
            break
        try:
            with urllib.request.urlopen("http://127.0.0.1:8123/health", timeout=5) as got:
                if got.status == 200:
                    say(f"listening after {time.time() - began:.0f} s")
                    return run
        except OSError:
            time.sleep(2)
    say(out.with_suffix(".server.txt").read_text()[-3000:])
    raise SystemExit("the model didn't start")


def sound(name):
    """One clip as the model gets it: as loud as speech, with a moment of quiet around it."""
    x, rate = sf.read(clips / f"{name}.wav", always_2d=True)
    x = x.mean(axis=1)
    x = np.concatenate([np.zeros(rate // 2), 0.7 * x / np.abs(x).max(), np.zeros(rate)])
    file = io.BytesIO()
    sf.write(file, x, rate, format="WAV", subtype="PCM_16")
    return {"type": "input_audio", "input_audio": {"data": base64.b64encode(file.getvalue()).decode(), "format": "wav"}}


def ask(clip, text, tokens, letters=False):
    content = [sound(name) for name in clip.split("+")] + ([{"type": "text", "text": text}] if text else [])
    body = {"messages": [{"role": "user", "content": content}], "temperature": 0, "max_tokens": tokens, "cache_prompt": True}
    if letters:
        body |= {"logprobs": True, "top_logprobs": 20}
    request = urllib.request.Request("http://127.0.0.1:8123/v1/chat/completions", json.dumps(body).encode(), {"Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=900) as got:
        return json.load(got)["choices"][0]


def choose(clip, question, choices):
    """How likely the model finds each choice, whatever its place in the list."""
    keys, sums = list(choices), defaultdict(float)
    for turn in range(len(keys)):
        order = keys[turn:] + keys[:turn]
        listed = "\n".join(f"{LETTERS[i]}. {choices[key]}" for i, key in enumerate(order))
        got = ask(clip, f"{question}\n{listed}\nAnswer with the letter only.", 1, letters=True)
        odds = [0.0] * len(order)
        for token in got["logprobs"]["content"][0]["top_logprobs"]:
            letter = re.sub(r"[^A-Za-z]", "", token["token"]).upper()
            if len(letter) == 1 and letter in LETTERS[:len(order)]:
                odds[LETTERS.index(letter)] += math.exp(token["logprob"])
        for key, value in zip(order, odds):
            sums[key] += value / max(sum(odds), 1e-9) / len(keys)
    return dict(sums)


server, report, began = ready(), {}, time.time()
try:
    jobs = [(clip, s) for s in sets for clip in s["clips"]]
    jobs.sort(key=lambda job: job[0])  # All questions about a clip in a row: it only has to listen once.
    for clip, s in jobs:
        if "choices" in s:
            answer = choose(clip, s["ask"], s["choices"])
            right, best = s["clips"][clip], max(answer, key=answer.get)
            mark = "" if not right else "RIGHT" if right == best else "wrong"
            say(f"[{time.time() - began:5.0f} s] {s['name']:10} {clip:28} {best} {answer[best]:.0%} {mark}   " + ", ".join(f"{k} {v:.0%}" for k, v in sorted(answer.items(), key=lambda kv: -kv[1])[1:4]))
        else:
            answer = ask(clip, s.get("ask", ""), s.get("tokens", 60))["message"]["content"].strip()
            say(f"[{time.time() - began:5.0f} s] {s['name']:10} {clip:28} " + answer.replace("\n", " / "))
        report.setdefault(s["name"], {})[clip] = answer
        out.write_text(json.dumps(report, indent=1), encoding="utf-8")
finally:
    server.terminate()

say()
for s in sets:
    if "choices" in s and any(s["clips"].values()):
        rows = [(right, report[s["name"]][clip]) for clip, right in s["clips"].items() if right]
        hits = sum(right == max(odds, key=odds.get) for right, odds in rows)
        say(f"{s['name']}: {hits} of {len(rows)} right, chance would be {len(rows) / len(s['choices']):.1f}; on average {np.mean([odds[right] for right, odds in rows]):.0%} for the right one")
        for key in s["choices"]:
            mine = [odds for right, odds in rows if right == key]
            if mine:
                say(f"   {key:12} heard as " + ", ".join(f"{k} {np.mean([odds[k] for odds in mine]):.0%}" for k in sorted(s["choices"], key=lambda k: -np.mean([odds[k] for odds in mine]))))
