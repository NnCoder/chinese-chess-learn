"""Smoke test the running local service and save a sample in the project root."""
import array
import json
from pathlib import Path
import time
import urllib.request
import wave

base = 'http://127.0.0.1:9880'
http = urllib.request.build_opener(urllib.request.ProxyHandler({}))
print(json.load(http.open(base + '/health', timeout=5)))
assert '语音试听' in http.open(base + '/', timeout=5).read().decode()
request = urllib.request.Request(
    base + '/tts',
    json.dumps({'text': '第三回合，红方炮二平五，瞄准中卒。黑方跳马护卒，红方可以先出直居，抢占二路。'}).encode(),
    {'X-Yijie': '1', 'Content-Type': 'application/json'},
)
def fetch():
    start = time.monotonic()
    with http.open(request, timeout=100) as response:
        assert response.headers.get_content_type() == 'audio/wav'
        data = response.read()
    print('Seconds:', round(time.monotonic() - start, 3))
    return data

data = fetch()
assert data == fetch()
path = Path(__file__).resolve().parents[1] / 'cosyvoice-demo.wav'
path.write_bytes(data)
with wave.open(str(path)) as audio:
    seconds = audio.getnframes() / audio.getframerate()
    peak = max(array.array('h', audio.readframes(audio.getnframes())))
    assert seconds > 2 and peak > 500
    print(audio.getparams(), seconds, peak)
