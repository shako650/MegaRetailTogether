"""Combine timed game captures and the original in-game synthesized sounds."""
import json, wave, subprocess, sys
from pathlib import Path
src = Path('build/restock')
events = json.loads((src/'events.json').read_text())
track = bytearray(round(len(list(src.glob('*.png')))*22050/24)*2)
for sound,frame in events:
    offset=round(frame*22050/24)*2
    with wave.open(str(src/(sound+'.wav')),'rb') as wav:
        assert wav.getframerate()==22050 and wav.getsampwidth()==2 and wav.getnchannels()==1
        data=wav.readframes(wav.getnframes())
        track[offset:offset+len(data)]=data
with wave.open(str(src/'clip.wav'),'wb') as audio:
    audio.setparams((1,2,22050,0,'NONE',''))
    audio.writeframes(track)
subprocess.run(['ffmpeg','-loglevel','error','-y','-framerate','24','-i',str(src/'%04d.png'),'-i',str(src/'clip.wav'),'-c:v','libx264','-preset','fast','-crf','15','-pix_fmt','yuv420p','-movflags','+faststart','-c:a','aac','-b:a','80k',sys.argv[1]],check=True)
