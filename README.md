# 1Click Recap Pro v2.0 (Android Free Edition)

Dark Obsidian + Red-Orange Gradient Pro UI နဲ့ 5-Step Pipeline (Video Import -> Transcription -> Translation -> Voice Over -> Render) ပါဝင်တဲ့ Flutter Android Project ဖြစ်ပါတယ်။

## ပါဝင်သော Screen များ
- **Home Screen:** Announcements, Create Dubbing, Episode Maker, API Keys & Servers, Storage & Fonts, Floating Menu
- **Import Video:** Video picker + FFprobe metadata preview + Project Name + Pro Mode toggle
- **5-Step Pipeline:** Video Import -> AssemblyAI Transcription -> Gemini Multi-Key Pool Translation -> 14 Voices (Edge-TTS / VoxCPM) -> On-Device FFmpeg Render
- **API Keys:** AssemblyAI + Gemini Key Pool (`Ready / Cooling / Daily / Unusable` status + `Check all`)
- **Servers:** VoxCPM Server 1, VoxCPM Server 2, Render Server URL (optional — မထည့်ရင် ဖုန်းထဲတင် Render လုပ်သည်)
- **Fonts and Logo:** Custom `.ttf/.otf` Subtitle Font & PNG Logo uploader
- **Storage:** Circular glowing gauge + Orphaned files / Caches / Shared render sources cleaner

## APK ထုတ်နည်း (GitHub Actions — PC မလို)
1. ဒီ Zip ဖြည်ပြီး `oneclick_recap_v2` အထဲက ဖိုင်အားလုံးကို GitHub repo အသစ်ထဲ တင်ပါ။
2. **Actions** -> **Build 1Click Recap Pro APK** -> **Run workflow** နှိပ်ပါ။
3. ပြီးရင် **Artifacts** အောက်က `1Click-Recap-Pro-v2-APK` ကို ဒေါင်းပြီး Android ဖုန်းမှာ install လုပ်သုံးနိုင်ပါပြီ။
