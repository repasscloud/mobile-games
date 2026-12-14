"""Speaks voice-over lines with Kokoro (hexgrad/Kokoro-82M), loading the model once.

Run by make_videos.py with kokoro-blog-reader's Python (the same setup
swoovr-marketing's voice.sh uses):

  <kokoro python> tool/kokoro_tts.py jobs.json

jobs.json: {"voice": "af_heart", "speed": 1.0, "pause": 0.3,
            "lines": [{"text": "...", "out": "/abs/path.wav"}, ...]}

Kokoro barely pauses at a full stop inside a line, so each sentence is spoken
on its own with `pause` seconds of silence between them.
"""
import json
import re
import sys

import numpy as np
import soundfile as sf
from kokoro import KPipeline

RATE = 24000


def sentences(text):
    return [s for s in re.split(r'(?<=[.!?])\s+', text.strip()) if s]


def main():
    job = json.load(open(sys.argv[1]))
    voice, speed = job['voice'], job.get('speed', 1.0)
    gap = np.zeros(int(job.get('pause', 0.3) * RATE), dtype=np.float32)
    pipe = KPipeline(lang_code=voice[0], repo_id='hexgrad/Kokoro-82M')
    for line in job['lines']:
        parts = []
        for i, sentence in enumerate(sentences(line['text'])):
            if i:
                parts.append(gap)
            for r in pipe(sentence, voice=voice, speed=speed):
                if r.audio is not None:
                    a = r.audio.numpy() if hasattr(r.audio, 'numpy') else r.audio
                    parts.append(a.astype(np.float32))
        sf.write(line['out'], np.concatenate(parts), RATE)
        print(line['out'], flush=True)


if __name__ == '__main__':
    main()
