---
name: voicestudio-ses
description: Kayıtlı klon sesle (VoiceStudio / OmniVoice) bir metni okutup WAV üretir. Çizgi short, video seslendirmesi veya ses denemesi için "klon sesle oku", "VoiceStudio ile seslendir" gibi isteklerde kullan. Ticari olmayan kullanım içindir.
---

# VoiceStudio ile klon ses

Referans ses: `Kasa/Marka/Ses/referans.wav` (bkz. `Kasa/Marka/Ses/Ses Notu.md`). Çıktı `cizgi-short`'ta `work/voice.wav` olarak kullanılabilir.

## Kurallar
- **Ticari olmayan.** OmniVoice lisansı CC-BY-NC. Gelirli kanal, müşteri veya reklam işi ise başla**ma**; kullanıcıya söyle, lisansı uygun başka motor öner.
- Referans sesi `claude-kit`'e, dış hizmete veya başka repoya onaysız gönderme.
- **Model indirmeden önce** boyut ve lisansı söyleyip onay al; lisans kabulünü (`/models/licenses/accept`) ancak kullanıcı açıkça "kabul ediyorum" derse ver. Önceki oturumdaki onay yeni oturumu kapsamaz.
- Claude sesi duyamaz: doğrulama süre + ses seviyesi + Whisper dökümüyle yapılır. Benzerlik ve kaliteyi kullanıcı dinleyerek değerlendirir.

## 1. Kurulum (konteyner geçicidir; her yeni oturumda gerekir, ~6 GB, birkaç dakika)
Ortamın ağ izin listesinde şunlar olmalı: `download.pytorch.org`, `download-r2.pytorch.org`, `github.com`, `objects.githubusercontent.com`, `release-assets.githubusercontent.com`, `huggingface.co`, `us.aws.cdn.hf.co` (+ `cdn-lfs.huggingface.co`, `cas-bridge.xethub.hf.co`). Eksikse 403 gelir; `update_environment` ile ekle.

GitHub'daki VoiceStudio release/API sayfaları proxy'de kapalıdır; kaynaktan kur:
```bash
cd /home/user && find . -maxdepth 1 -name '*:*'          # boş çıkmalı
mkdir -p debpalash && GIT_LFS_SKIP_SMUDGE=1 git clone --depth 1 https://github.com/debpalash/voicestudio /home/user/debpalash/voicestudio
cd /home/user/debpalash/voicestudio && node electron/scripts/node-version.mjs && bun install
UV_PYTHON_PREFERENCE=only-system OMNIVOICE_TORCH_VARIANT=cpu bun run setup:api   # Python 3.11 sistemde var; CPU PyTorch
(UV_PYTHON_PREFERENCE=only-system OMNIVOICE_TORCH_VARIANT=cpu ELECTRON_DISABLE_SANDBOX=1 nohup xvfb-run -a -s "-screen 0 1440x900x24" bun run dev > <scratchpad>/dev.log 2>&1 &)
```
Backend `http://localhost:3900`. Kontrol: `curl localhost:3900/health` → `{"status":"ok","device":"cpu",...}`. Cihaz CPU'dur; GPU varsayma.
Analitik onay penceresine kullanıcı adına cevap verme.

## 2. Modeller (her biri için onay al)
`GET /models` → `installed:false` ise `POST /models/install` `{"repo_id":"…"}`; `GET /models/install/status` ile bekle (Monitor + until döngüsü; bitiş = `jobs` boş **ve** `/models`'ta `installed:true`). `failed` olursa dur. Hata sonrası backend ~1 dk bekleme uygular.
- `k2-fsa/OmniVoice` — ~2,4 GB (diskte ~3,3 GB), klonlama için; lisans ticari olmayan.
- `Systran/faster-whisper-base` — ~0,15 GB, MIT (kayıtta "unreviewed"); doğrulama için.
OmniVoice ilk `/generate`'te `403 model_licence_required` verir; kullanıcı kabul ederse `POST /models/licenses/accept` `{"repo_id":"k2-fsa/OmniVoice","fingerprint":"<403 cevabındaki v2:…>","accepted":true}`.

## 3. Üretim
```bash
curl -s -X POST localhost:3900/generate -F 'text=<METIN>' -F engine=omnivoice \
  -F ref_audio=@/home/user/ardarda/Kasa/Marka/Ses/referans.wav -o ses.wav
```
Cümleyi bölmeden ver; uzun metinde paragraf paragraf üret. İsteğe bağlı: `-F ref_text='<referanstaki konuşma>'` kaliteyi artırır.

## 4. Doğrulama
`ffprobe` süre, `ffmpeg -af volumedetect` seviye; `curl -X POST localhost:3900/transcribe -F audio=@ses.wav` dökümü metinle karşılaştır. Sonuçta yaptığını ve **duyulmadığını** açıkça yaz.
