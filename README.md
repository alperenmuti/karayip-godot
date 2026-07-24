# 🏴‍☠️ Karayip: Korsan İmparatorluğu (Godot)

Tarihi Karayip'te (İspanya · İngiltere · Fransa) geçen, **kuşbakışı, mobil odaklı, fizik ağırlıklı** korsan-strateji oyunu. Godot 4.7, GDScript, **kod-güdümlü** (sahneler çalışma zamanında kurulur, harici asset yok).

> Bir de tek-dosya HTML5 web sürümü var: `../karayip-korsani/index.html` (birebir tasarım referansı).

## 🎯 Amaç
Korsan olarak yüksel; para kazan, gemini/filonu büyüt, tayfanı yönet. **Öylece fetih yok** — önce bir **devlet seviyesine** ulaş (para + gemi sınıfı + filo + fethedilmiş liman + şöhret + tayfa/moral koşulları), sonra **Bağımsızlık İlan Et**. Ardından düşman limanlarını fethet.

## 📱 Kontroller
- **Sol joystick:** yukarı-aşağı = yelken aç/topla, sağ-sol = dümen.
- **◀ ATEŞ / ATEŞ ▶:** sol/sağ borda yaylım ateşi (otomatik nişan yardımı, geri tepme + ekran sarsıntısı).
- **🔥:** yangını söndür.
- **Yeşil buton:** bağlama göre **Liman** / **Yağmala** / **Fethet**.
- **≡:** Kaptanın Kamarası (Tayfa · Filo · Siyaset). Limanda: Pazar · Tersane · Meyhane.
- **Masaüstü test:** W/S yelken · A/D dümen · Q/E borda · Space aksiyon.

## ⚙️ Fizik (özel motor)
- **Çok bileşenli dalga alanı** (`WaveField`, Gerstner benzeri) → yükseklik + eğim; gemiler dalgayla **yalpalar** (sahte-3D roll/pitch/heave).
- **Rüzgâr yelken fiziği** (`Wind`): "point of sail" verim eğrisi — rüzgâra karşı (irons) yavaş, apaz hızlı; heel (yatma) + leeway (yana kayma).
- **Atalet + omurga sürüklenmesi:** düşük ileri sürtünme, yüksek yanal sürtünme → gerçekçi dönüş/kayma; dümen otoritesi hıza bağlı.
- **Vuruş hissi:** geri tepme, ekran sarsıntısı, hasar flash'ı, kıymık/enkaz parçacıkları, prosedürel ses (top/çarpma/sıçrama).
- **Gemi parçalanması & batma:** enkaz + duman, gemi yana yatıp suya gömülür.
- **Ateş/alev fiziği:** yangın gövdeyi yer, yeniden alevlenebilir; söndürülmezse batırır.

## 🌊 Sistemler
- **3 ulus + korsan + tüccar** AI (donanma seni avlar, korsanlar saldırır, tüccarlar kaçar); ulus bazlı **itibar** + **şöhret**.
- **Ekonomi:** 7 mal, limanlara göre fiyat + uzmanlık; ucuza al, pahalıya sat.
- **Tayfa mikro-yönetimi:** günlük erzak/rom tüketimi, maaş, **moral**; erzaksız/maaşsız kalırsan → **isyan**.
- **Filo:** düşmanı %40 canın altına düşür → **Yağmala** ile filoya kat (maks 4; filo seni takip eder, savaşır).
- **Yükseltme:** gövde/top/yelken/ambar (Lv5) + 5 sınıf bayrak gemisi (Şalup → Kadırga-i Şah).
- **Liman fethi** (devlet kurduktan sonra) + **fırtına/dalga** döngüsü + gündüz/gece.

## 📲 Telefona Kurulum (APK)
Hazır APK **[Releases](https://github.com/alperenmuti/karayip-godot/releases)** bölümünde (`karayip-korsani.apk`, ~27 MB, arm64).
1. Telefonundan Releases'e gir, APK'yı indir.
2. "Bilinmeyen kaynaklara izin ver" deyip kur.
3. Aç ve oyna. (Debug imzalı; Play Store dağıtımı için release keystore ile yeniden imzalanmalı.)

## ▶️ Masaüstünde Çalıştırma
Godot 4.7+ ile `project.godot`'u aç ve oynat (F5). Ana sahne: `scenes/Main.tscn`.

## 🔨 APK Yeniden Üretme
JDK 17 + Android SDK (build-tools;34.0.0, platforms;android-34) kurulu olmalı; Godot editör ayarlarında Android SDK/JDK yolları set edilir. Sonra:
```
godot --headless --export-debug "Android" build/karayip-korsani.apk
```

## 📂 Yapı
```
autoload/   Game, Wind, WaveField, AudioManager (singleton'lar)
scenes/     Main, Ship, Cannonball, Port (+ Main.tscn giriş)
scripts/ai/ AIController (donanma/korsan/tüccar/filo beyni)
scripts/ui/ HUD (mobil arayüz)
shaders/    water.gdshader (deniz)
```
