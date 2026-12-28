"""Check notation assembly independently of the model and via localhost."""
import io
import json
from pathlib import Path
from time import perf_counter
from urllib.request import build_opener, ProxyHandler, Request

import numpy as np
import soundfile as sf
from chess_voice import ChessVoice, UNITS

root = Path(__file__).resolve().parents[1]
base = 'http://127.0.0.1:9880'
http = build_opener(ProxyHandler({}))
health = json.load(http.open(base + '/health', timeout=5))
assert health['units'] == len(UNITS)
voice = ChessVoice(root / '.cosyvoice' / 'units' / health['speaker'], 22050)

# Any unexpected call to the model will fail because narrate is None.
for move in ['车二平五', '前車進三', '中兵平四', '後砲退９', '將5進1', '二兵平三', '仕六进五']:
    audio = voice.render(move, None)
    assert len(audio) > 11025 and np.max(np.abs(audio)) <= .86
seen = []
voice.render('红方车二平五，黑方馬8進7。', lambda text: seen.append(text) or np.zeros(1))
assert seen == ['红方', '，黑方']
print('All notation and mixed-text checks passed.')

def request(text):
    req = Request(base + '/tts', json.dumps({'text': text}).encode(),
                  {'X-Yijie': '1', 'Content-Type': 'application/json'})
    start = perf_counter()
    data = http.open(req, timeout=10).read()
    print(text, round((perf_counter()-start)*1000, 2), 'ms')
    audio, rate = sf.read(io.BytesIO(data))
    assert rate == voice.rate
    np.testing.assert_allclose(audio, voice.render(text, None), atol=1/32768)
    return data

first = request('车二平五')
assert first == request('車２平５') == request('居二平五')
request('马八进七，炮二平五。前车退三，將5進1。')
