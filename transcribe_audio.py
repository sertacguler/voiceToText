import whisper
import json

model = whisper.load_model("small")  # small/medium/large seçenekleri
result = model.transcribe("audio.mp3", word_timestamps=True)

# Word bazında timestamp çıkar
words = []
for segment in result["segments"]:
    for w in segment["words"]:
        words.append({
            "text": w["word"].strip(),
            "start": w["start"],
            "end": w["end"]
        })

# JSON’a kaydet
with open("timestamps.json", "w") as f:
    json.dump(words, f, indent=2)

print("timestamps.json oluşturuldu ✅")
