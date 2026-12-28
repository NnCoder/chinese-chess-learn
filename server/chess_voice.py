"""Persistent CosyVoice units for Chinese chess notation."""
from functools import lru_cache
import re
import numpy as np
import soundfile as sf

DIGITS = '一二三四五六七八九'
PIECES = '车马炮兵卒帅将士相象'
UNITS = PIECES + DIGITS + '进退平前中后'
ALIASES = str.maketrans('車居馬砲帥將仕進後123456789１２３４５６７８９',
                        '车车马炮帅将士进后' + DIGITS * 2)
P = '[车車居马馬炮砲兵卒帅帥将將仕士相象]'
N = '[一二三四五六七八九1-9１-９]'
MOVE = re.compile(f'((?:{P}{N}|(?:[前中后後]|{N}){P})[进進退平]{N})')
PAUSE = re.compile(r'[\s，。；、！？,.!?;：:]*')


def prepare(folder, rate, generate):
    folder.mkdir(parents=True, exist_ok=True)
    for char in UNITS:
        target = folder / (char + '.wav')
        if target.exists():
            try:
                info = sf.info(target)
                if info.samplerate == rate and info.channels == 1 and info.frames > rate * .15:
                    continue
            except RuntimeError:
                pass
        word = {'车': '居', '将': '酱', '相': '象', '卒': '足'}.get(char, char)
        for suffix in '。！，':
            data = generate(word + suffix)
            peak = np.max(np.abs(data), initial=0)
            active = np.flatnonzero(np.abs(data) > max(.002, peak * .023))
            if not active.size or peak < .015:
                continue
            data = data[max(0, active[0] - rate//40):active[-1] + rate//25]
            if .16 < len(data)/rate < .86:
                tmp = target.with_suffix('.tmp')
                sf.write(tmp, data, rate, format='WAV', subtype='PCM_16')
                tmp.replace(target)
                break
        else:
            raise RuntimeError(f'Cannot generate speech unit {char}')


class ChessVoice:
    def __init__(self, folder, rate):
        self.rate = rate
        self.units = {}
        for char in UNITS:
            data, sr = sf.read(folder / (char + '.wav'), dtype='float32')
            if sr != rate or data.ndim != 1:
                raise ValueError(char)
            # Match the perceived level of each token without clipping peaks.
            rms = np.sqrt(np.mean(data ** 2))
            data *= min(.045 / max(rms, .001), .85 / max(np.abs(data).max(), .001))
            fade = np.linspace(0, 1, rate // 160)
            data[:len(fade)] *= fade
            data[-len(fade):] *= fade[::-1]
            self.units[char] = data

    def silence(self, ms):
        return np.zeros(self.rate * ms // 1000, dtype='float32')

    @lru_cache(maxsize=128)
    def move(self, text):
        return np.concatenate([self.units[text[0]], self.units[text[1]],
                               self.silence(45), self.units[text[2]], self.units[text[3]]])

    def render(self, text, narrate):
        parts = MOVE.split(text)
        if len(parts) == 1:
            return narrate(text)
        audio = []
        for index, part in enumerate(parts):
            if index % 2:
                if index > 1 and not parts[index - 1]:
                    audio.append(self.silence(180))
                audio.append(self.move(part.translate(ALIASES)))
            elif part and PAUSE.fullmatch(part):
                audio.append(self.silence(250 if '。' in part else 155))
            elif part:
                audio.append(narrate(part.strip()))
        return np.concatenate(audio)
