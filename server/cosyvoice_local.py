"""Local CosyVoice SFT service for Yijie. No audio uploads or remote models."""
import io
import json
import logging
import os
import re
import sys
import threading
from functools import lru_cache
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

root = Path(__file__).resolve().parents[1] / ".cosyvoice"
sys.path[:0] = [str(root / name) for name in ("CosyVoice-main", "Matcha-TTS-main")]
os.environ["HF_HUB_OFFLINE"] = "1"
os.environ["HF_HOME"] = str(root / "hf")
os.environ["MPLBACKEND"] = "Agg"
# Preset SFT receives normalized chess text. Prevent the optional frontend
# from attempting to fetch its own ModelScope assets during startup.
sys.modules["wetext"] = None
os.environ["MPLCONFIGDIR"] = str(root / "mpl")
import torch
import soundfile as sf
from cosyvoice.cli.cosyvoice import CosyVoice
from chess_voice import ChessVoice, prepare, MOVE, PAUSE

torch.set_num_threads(4)
# SFT only uses text tokens and preset speaker embeddings. Exclude training
# processors and reference-audio preprocessing from the inference config.
model = root / "model"
original = model / "training.yaml"
if not original.exists():
    (model / "cosyvoice.yaml").rename(original)
config = original.read_text(encoding="utf8")
config = config[:config.index("parquet_opener:")] + config[config.index("get_tokenizer:"):config.index("tokenize:")] + "feat_extractor: null\n"
(model / "cosyvoice.yaml").write_text(config, encoding="utf8")
voice = CosyVoice(str(model))
logging.getLogger().setLevel(logging.WARNING)
speaker = os.getenv("YIJIE_SPEAKER", "中文男")
if speaker not in voice.list_available_spks():
    raise ValueError(voice.list_available_spks())
device = torch.cuda.get_device_name() if torch.cuda.is_available() else "CPU"
lock = threading.Lock()


@lru_cache(maxsize=48)
def narrate(text):
    chunks = [part["tts_speech"].cpu() for part in voice.inference_sft(
        text, speaker, stream=False, text_frontend=False)]
    return torch.cat(chunks, dim=-1).flatten().numpy()


folder = root / "units" / speaker
prepare(folder, voice.sample_rate, narrate)
chess = ChessVoice(folder, voice.sample_rate)


@lru_cache(maxsize=12)
def synth(text):
    data = chess.render(text, narrate)
    out = io.BytesIO()
    sf.write(out, data, voice.sample_rate, format="WAV", subtype="PCM_16")
    return out.getvalue()


class Handler(BaseHTTPRequestHandler):
    def setup(self):
        super().setup()
        self.connection.settimeout(10)

    def valid(self):
        origin = self.headers.get("Origin")
        return self.headers.get("Host") in ("localhost:9880", "127.0.0.1:9880") and (
            not origin or re.fullmatch(r"http://(localhost|127\.0\.0\.1)(:\d+)?", origin))

    def send(self, body, mime):
        self.send_response(200)
        if self.headers.get("Origin"):
            self.send_header("Access-Control-Allow-Origin", self.headers["Origin"])
            self.send_header("Access-Control-Allow-Headers", "Content-Type, X-Yijie")
            self.send_header("Access-Control-Allow-Methods", "POST, GET, OPTIONS")
        self.send_header("Content-Type", mime)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def do_OPTIONS(self):
        if not self.valid():
            return self.send_error(403)
        self.send(b"", "text/plain")

    def do_GET(self):
        if self.valid() and self.path == "/":
            return self.send(Path(__file__).with_name("voice.html").read_bytes(),
                             "text/html; charset=utf-8")
        if not self.valid() or self.path != "/health":
            return self.send_error(404)
        self.send(json.dumps(dict(speaker=speaker, device=device,
                                  units=len(chess.units))).encode(), "application/json")

    def do_POST(self):
        if not self.valid() or self.headers.get("X-Yijie") != "1":
            return self.send_error(403)
        if self.path != "/tts":
            return self.send_error(404)
        try:
            size = int(self.headers.get("Content-Length", "0"))
            if not 0 < size <= 4096:
                return self.send_error(413)
            text = json.loads(self.rfile.read(size))["text"]
            if not isinstance(text, str) or not 1 <= len(text.strip()) <= 120 or "<|" in text:
                return self.send_error(400)
        except (KeyError, TypeError, ValueError):
            return self.send_error(400)
        text = text.strip()
        cached = MOVE.search(text) and PAUSE.fullmatch(MOVE.sub('', text))
        if not cached and not lock.acquire(blocking=False):
            return self.send_error(503)
        try:
            audio = synth(text)
        except Exception:
            logging.exception("Synthesis failed")
            return self.send_error(500)
        finally:
            if not cached:
                lock.release()
        self.send(audio, "audio/wav")


if __name__ == "__main__":
    server = ThreadingHTTPServer(("127.0.0.1", 9880), Handler)
    print("CosyVoice ready", speaker, device, "http://127.0.0.1:9880", flush=True)
    server.serve_forever()
