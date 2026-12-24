<div align="center">

# 🗡️ Zindanları Fethet (Shattered Fate 3D) — İzometrik 3D Aksiyon-RPG & Dungeon Crawler

**Three.js WebGL 3D aksiyon-RPG motorunu, Flutter izometrik oyun katmanını ve Capacitor Android paketleme mimarisini bir araya getiren hibrit zindan keşif oyunu.**

![Three.js](https://img.shields.io/badge/Three.js-3D_WebGL-000000?style=flat-square&logo=threedotjs&logoColor=white)
![JavaScript](https://img.shields.io/badge/JavaScript-ES6%2B-F7DF1E?style=flat-square&logo=javascript&logoColor=black)
![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?style=flat-square&logo=flutter&logoColor=white)
![Capacitor](https://img.shields.io/badge/Capacitor-6-119EFF?style=flat-square&logo=capacitor&logoColor=white)

</div>

---

## ⚔️ Öne Çıkan Oyun Mekanikleri

- **🕹️ 3D İzometrik Savaş & Yetenek Setleri (`web3d/`):** GLTF/GLB 3D karakter modelleri, bekleme süreli (cooldown) aktif yetenek kitleri, akıcı mobil/masaüstü kontrolleri ve özel HUD arayüzü (`hud.css`).
- **👹 Düşman Dalgaları & Boss Yapay Zekâsı:** Farklı saldırı kalıplarına sahip 3D zindan yaratıkları ve aşamalı Boss karşılaşmaları.
- **📈 Seviye Atlama, XP & Mağaza Sistemi:** Başlangıç ekranı, altın ekonomisi, ekipman/geliştirme mağazası ve karakter istatistik ilerlemesi.
- **🏛️ Çift Katmanlı Mimari:**
  - `web3d/` — **Three.js + JavaScript** tabanlı 3D WebGL oyun istemcisi ve **Capacitor 6** mobil kapsayıcısı.
  - `lib/` — **Flutter (Dart)** tabanlı izometrik kasaba/zindan haritası (`iso_town_map.dart`, `iso_dungeon_game.dart`) ve RPG arayüz katmanı.

---

## 🚀 Kurulum ve Çalıştırma

### 1. Three.js 3D Web Sürümü
```bash
npm install
npm run serve
```
Tarayıcıda `http://localhost:8088` adresini açın.

### 2. Capacitor Android Senkronizasyonu
```bash
npm run cap:sync
```

### 3. Flutter İstemcisi
```bash
flutter pub get
flutter run
```
