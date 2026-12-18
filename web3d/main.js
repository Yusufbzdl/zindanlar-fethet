import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';

// --- GAME STATE + OFFLINE LOCALSTORAGE SAVE ---
const SAVE_KEY = 'shattered_fate_save_v1';
const saved = (() => {
  try { return JSON.parse(localStorage.getItem(SAVE_KEY) || '{}'); } catch { return {}; }
})();

const state = {
  started: false,
  sceneMode: 'town', // 'town' | 'dungeon'
  stage: saved.stage ?? 1,
  level: saved.level ?? 9,
  xp: saved.xp ?? 42,
  xpToNext: 100,
  diamonds: saved.diamonds ?? 1200,
  gold: saved.gold ?? 2506,
  weaponPlus: saved.weaponPlus ?? 1,
  activeClassName: saved.activeClassName ?? 'Kaos Şövalyesi',
  unlockedClasses: saved.unlockedClasses ?? ['Kaos Şövalyesi', 'Hiçlik Büyücüsü', 'Kan Biçici', 'Rün Nişancısı'],
  epicPity: saved.epicPity ?? 0,
  mythicPity: saved.mythicPity ?? 0,
  hpPots: saved.hpPots ?? 3,
  mpPots: saved.mpPots ?? 2,
  hp: saved.maxHp ?? 100,
  maxHp: saved.maxHp ?? 100,
  mp: 100,
  maxMp: 100,
  shield: 0,
  bossHp: 10000,
  bossMaxHp: 10000,
  bossAttackCd: 2.5,
  shakeTime: 0,
  shakeStrength: 0,
  summonTimer: 0,
  dashTimer: 0,
  invulnTimer: 0,
  cds: { dash: 0, s1: 0, s2: 0, s3: 0 },
};

const CLASS_KITS = {
  'Kaos Şövalyesi': { s1: 'Deprem', s2: 'Kasırga', s3: 'Kıyamet', col: 0xff4d4d },
  'Hiçlik Büyücüsü': { s1: 'Buz Mızrağı', s2: 'Gölge Adımı', s3: 'Meteor', col: 0xc084fc },
  'Kan Biçici': { s1: 'Zehir Hançer', s2: 'Kan Kükreme', s3: 'Ölüm Dansı', col: 0xf43f5e },
  'Rün Nişancısı': { s1: 'Delici Ok', s2: 'Tuzak', s3: 'Yıldız Yağmuru', col: 0x38bdf8 },
};

function saveProgress() {
  try {
    localStorage.setItem(SAVE_KEY, JSON.stringify({
      stage: state.stage,
      level: state.level,
      xp: state.xp,
      diamonds: state.diamonds,
      gold: state.gold,
      weaponPlus: state.weaponPlus,
      maxHp: state.maxHp,
      activeClassName: state.activeClassName,
      unlockedClasses: state.unlockedClasses,
      epicPity: state.epicPity,
      mythicPity: state.mythicPity,
      hpPots: state.hpPots,
      mpPots: state.mpPots,
    }));
  } catch {}
}

function applyClassKit(name) {
  state.activeClassName = name;
  const kit = CLASS_KITS[name] || CLASS_KITS['Kaos Şövalyesi'];
  document.getElementById('hero-class-label').textContent = name.toUpperCase();
  document.getElementById('name-s1').textContent = kit.s1;
  document.getElementById('name-s2').textContent = kit.s2;
  document.getElementById('name-s3').textContent = kit.s3;
  saveProgress();
}

document.getElementById('gold-pill').textContent = `🪙 ${state.gold.toLocaleString()} Altın`;
document.getElementById('diamond-pill').textContent = `💎 ${state.diamonds.toLocaleString()} Elmas`;
document.getElementById('hero-lvl').textContent = `L${state.level}`;
document.getElementById('pot-hp-cnt').textContent = state.hpPots;
document.getElementById('pot-mp-cnt').textContent = state.mpPots;
applyClassKit(state.activeClassName);

const CLASSES = [
  { name: 'MYTHIC EJDERHA ŞÖVALYESİ', sub: 'Ateş Bağışıklığı & +30% Ejder Hasarı', color: 0xf59e0b },
  { name: 'MYTHIC ZAMAN BÜKÜCÜ', sub: 'Zaman Kilidi (4 sn Dondurma)', color: 0x22d3ee },
  { name: 'MYTHIC HİÇLİK AZRAİLİ', sub: 'Ruh Hasadı (%25 Can Altı İnfaz)', color: 0xd946ef },
  { name: 'DESTANSI KAOS ŞÖVALYESİ', sub: 'Kıyamet Rün Baltası • Alevli Kasırga', color: 0xff4d4d },
];

// --- RENDERER & COMPOSER (MOBILE 60FPS OPTIMIZED) ---
const isMobile = /Android|iPhone|iPad|iPod/i.test(navigator.userAgent) || window.innerWidth < 900;
const canvas = document.getElementById('game-canvas');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: !isMobile, powerPreference: 'high-performance' });
renderer.setSize(window.innerWidth, window.innerHeight);
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
renderer.shadowMap.enabled = !isMobile;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.15;

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x06040b);
scene.fog = new THREE.FogExp2(0x080510, 0.022);

// Isometric Orthographic Camera
const frustumSize = 18;
let aspect = window.innerWidth / window.innerHeight;
const camera = new THREE.OrthographicCamera(
  (-frustumSize * aspect) / 2,
  (frustumSize * aspect) / 2,
  frustumSize / 2,
  -frustumSize / 2,
  0.1,
  120
);
const camOffset = new THREE.Vector3(16, 17, 16);
camera.position.copy(camOffset);
camera.lookAt(0, 0, 0);

const composer = new EffectComposer(renderer);
composer.addPass(new RenderPass(scene, camera));
const bloomPass = new UnrealBloomPass(
  new THREE.Vector2(window.innerWidth, window.innerHeight),
  isMobile ? 0.55 : 0.85, // lighter bloom on mobile GPU
  0.5,
  0.35
);
composer.addPass(bloomPass);

// --- PROCEDURAL STONE COBBLESTONE TEXTURE ---
function createStoneTexture(baseHex, lineHex) {
  const c = document.createElement('canvas');
  c.width = 512;
  c.height = 512;
  const ctx = c.getContext('2d');
  ctx.fillStyle = baseHex;
  ctx.fillRect(0, 0, 512, 512);

  for (let y = 0; y < 512; y += 64) {
    const shift = (y / 64) % 2 === 0 ? 0 : 32;
    for (let x = -32; x < 512; x += 64) {
      const shade = 14 + Math.floor(Math.random() * 16);
      ctx.fillStyle = `rgba(255,255,255,${shade / 255})`;
      ctx.fillRect(x + shift + 3, y + 3, 58, 58);
      ctx.strokeStyle = lineHex;
      ctx.lineWidth = 3;
      ctx.strokeRect(x + shift, y, 64, 64);
    }
  }
  const tex = new THREE.CanvasTexture(c);
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(8, 8);
  return tex;
}

// --- LIGHTING (Warm Torch & Atmospheric Night Sky) ---
const ambient = new THREE.AmbientLight(0x523f78, 1.5);
scene.add(ambient);

const hemi = new THREE.HemisphereLight(0x818cf8, 0x1e162a, 1.25);
scene.add(hemi);

const dirLight = new THREE.DirectionalLight(0xc7d2fe, 1.45);
dirLight.position.set(14, 26, 12);
dirLight.castShadow = true;
dirLight.shadow.mapSize.width = 1024;
dirLight.shadow.mapSize.height = 1024;
dirLight.shadow.camera.left = -20;
dirLight.shadow.camera.right = 20;
dirLight.shadow.camera.top = 20;
dirLight.shadow.camera.bottom = -20;
scene.add(dirLight);

// --- GROUPS ---
const townGroup = new THREE.Group();
const dungeonGroup = new THREE.Group();
dungeonGroup.visible = false;
scene.add(townGroup);
scene.add(dungeonGroup);

// ================= 1. 3D TOWN SQUARE (KADER SIĞINAĞI) =================
const townFloorMat = new THREE.MeshStandardMaterial({
  map: createStoneTexture('#1a1626', '#0a0812'),
  roughness: 0.78,
  metalness: 0.15,
});
const townFloor = new THREE.Mesh(new THREE.PlaneGeometry(42, 42), townFloorMat);
townFloor.rotation.x = -Math.PI / 2;
townFloor.receiveShadow = true;
townGroup.add(townFloor);

// Surrounding Medieval Buildings (Silhouettes with warm windows)
function addTownBuilding(x, z, w, h, d) {
  const bGroup = new THREE.Group();
  const body = new THREE.Mesh(
    new THREE.BoxGeometry(w, h, d),
    new THREE.MeshStandardMaterial({ color: 0x161220, roughness: 0.9 })
  );
  body.position.y = h / 2;
  bGroup.add(body);

  const roof = new THREE.Mesh(
    new THREE.ConeGeometry(Math.max(w, d) * 0.78, 2.6, 4),
    new THREE.MeshStandardMaterial({ color: 0x22162e, roughness: 0.85 })
  );
  roof.position.y = h + 1.3;
  roof.rotation.y = Math.PI / 4;
  bGroup.add(roof);

  const win = new THREE.Mesh(
    new THREE.PlaneGeometry(0.9, 1.2),
    new THREE.MeshBasicMaterial({ color: 0xff9e3d })
  );
  win.position.set(0, h * 0.55, d / 2 + 0.02);
  bGroup.add(win);

  bGroup.position.set(x, 0, z);
  townGroup.add(bGroup);
}
addTownBuilding(-8, -11, 5, 5.5, 4);
addTownBuilding(0, -12, 6, 6.2, 4.5);
addTownBuilding(9, -10, 5.5, 5.8, 4.5);
addTownBuilding(-12, 2, 4.5, 5.2, 6);
addTownBuilding(12, 4, 4.5, 5.5, 6);

// Center: Kader Sunağı Obeliski + Rotating Purple/Gold Rings
const obeliskGroup = new THREE.Group();
const obeliskBase = new THREE.Mesh(
  new THREE.CylinderGeometry(1.7, 2.2, 0.5, 8),
  new THREE.MeshStandardMaterial({ color: 0x1f192e, metalness: 0.4, roughness: 0.6 })
);
obeliskBase.position.y = 0.25;
obeliskGroup.add(obeliskBase);

const obeliskTower = new THREE.Mesh(
  new THREE.CylinderGeometry(0.35, 0.85, 3.6, 4),
  new THREE.MeshStandardMaterial({
    color: 0x251a3d,
    emissive: 0x6d28d9,
    emissiveIntensity: 0.85,
    roughness: 0.35,
  })
);
obeliskTower.position.y = 2.2;
obeliskTower.rotation.y = Math.PI / 4;
obeliskGroup.add(obeliskTower);

const ringPurple = new THREE.Mesh(
  new THREE.TorusGeometry(2.1, 0.06, 12, 48),
  new THREE.MeshBasicMaterial({ color: 0xc084fc })
);
ringPurple.rotation.x = Math.PI / 2;
ringPurple.position.y = 0.55;
obeliskGroup.add(ringPurple);

const ringGold = new THREE.Mesh(
  new THREE.TorusGeometry(1.4, 0.05, 12, 48),
  new THREE.MeshBasicMaterial({ color: 0xfde68a })
);
ringGold.position.y = 2.5;
obeliskGroup.add(ringGold);

// 8 Golden Rune Symbols on the Obelisk Floor Ring
for (let i = 0; i < 8; i++) {
  const ang = (Math.PI * 2 / 8) * i;
  const runeGlyph = new THREE.Mesh(
    new THREE.BoxGeometry(0.28, 0.05, 0.42),
    new THREE.MeshBasicMaterial({ color: 0xfde68a })
  );
  runeGlyph.position.set(Math.cos(ang) * 2.45, 0.06, Math.sin(ang) * 2.45);
  runeGlyph.rotation.y = -ang;
  obeliskGroup.add(runeGlyph);
}

// Warm Street Lanterns around the Town Plaza
const torchLights = [];
function addStreetLantern(x, z) {
  const lg = new THREE.Group();
  const post = new THREE.Mesh(
    new THREE.CylinderGeometry(0.08, 0.12, 3.2, 8),
    new THREE.MeshStandardMaterial({ color: 0x27272a })
  );
  post.position.y = 1.6;
  const bulb = new THREE.Mesh(
    new THREE.SphereGeometry(0.24, 10, 10),
    new THREE.MeshBasicMaterial({ color: 0xffb347 })
  );
  bulb.position.y = 3.3;
  const pl = new THREE.PointLight(0xff9f43, 8.5, 18);
  pl.position.y = 3.3;
  torchLights.push(pl);
  lg.add(post, bulb, pl);
  lg.position.set(x, 0, z);
  townGroup.add(lg);
}
addStreetLantern(-4.5, -5.5);
addStreetLantern(5.0, -5.5);
addStreetLantern(-5.0, 5.5);
addStreetLantern(5.0, 5.5);

// Left: Gölge Pazarı (Shadow Market Stalls with Purple & Gold Awning)
const marketGroup = new THREE.Group();
marketGroup.position.set(-6.5, 0, 4.5);
const stallBase = new THREE.Mesh(
  new THREE.BoxGeometry(2.8, 1.1, 1.4),
  new THREE.MeshStandardMaterial({ color: 0x451a03, roughness: 0.85 })
);
stallBase.position.y = 0.55;
const stallAwning = new THREE.Mesh(
  new THREE.ConeGeometry(2.1, 1.2, 4),
  new THREE.MeshStandardMaterial({ color: 0x6b21a8, emissive: 0x3b0764, emissiveIntensity: 0.4 })
);
stallAwning.position.y = 2.4;
stallAwning.rotation.y = Math.PI / 4;
const marketTrim = new THREE.Mesh(
  new THREE.BoxGeometry(2.9, 0.12, 1.5),
  new THREE.MeshBasicMaterial({ color: 0xfde68a })
);
marketTrim.position.y = 1.82;
const marketLantern = new THREE.PointLight(0xd946ef, 6, 11);
marketLantern.position.set(0, 2.0, 1.0);
marketGroup.add(stallBase, stallAwning, marketTrim, marketLantern);
townGroup.add(marketGroup);

const altarLight = new THREE.PointLight(0xa855f7, 8, 16);
altarLight.position.set(0, 3.2, 0);
obeliskGroup.add(altarLight);
townGroup.add(obeliskGroup);

// Golden Summon Light Pillar + 3D Hologram (Hidden until summon!)
const summonBeamMat = new THREE.ShaderMaterial({
  transparent: true,
  depthWrite: false,
  blending: THREE.AdditiveBlending,
  uniforms: { uTime: { value: 0 }, uOpacity: { value: 0 } },
  vertexShader: `
    varying vec2 vUv;
    void main() {
      vUv = uv;
      gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
    }
  `,
  fragmentShader: `
    uniform float uTime;
    uniform float uOpacity;
    varying vec2 vUv;
    void main() {
      float core = 1.0 - abs(vUv.x - 0.5) * 2.0;
      float fadeY = smoothstep(1.0, 0.1, vUv.y);
      float pulse = 0.8 + 0.2 * sin(uTime * 10.0 + vUv.y * 8.0);
      vec3 col = mix(vec3(1.0, 0.72, 0.15), vec3(1.0, 0.96, 0.75), core);
      gl_FragColor = vec4(col, pow(core, 1.4) * fadeY * pulse * uOpacity);
    }
  `,
});
const summonBeam = new THREE.Mesh(new THREE.CylinderGeometry(1.2, 1.4, 16, 24, 1, true), summonBeamMat);
summonBeam.position.y = 8;
summonBeam.visible = false;
townGroup.add(summonBeam);

const hologramMesh = new THREE.Mesh(
  new THREE.OctahedronGeometry(0.95, 1),
  new THREE.MeshBasicMaterial({ color: 0xfde68a, wireframe: true })
);
hologramMesh.position.y = 4.9;
hologramMesh.visible = false;
townGroup.add(hologramMesh);

// Right: Füzyon Örsü + Lava Light + Sparks (Points)
const forgeGroup = new THREE.Group();
forgeGroup.position.set(7.5, 0, 2.0);
const anvilMesh = new THREE.Mesh(
  new THREE.BoxGeometry(1.4, 0.9, 0.8),
  new THREE.MeshStandardMaterial({ color: 0x2e2e38, metalness: 0.8, roughness: 0.35 })
);
anvilMesh.position.y = 0.45;
forgeGroup.add(anvilMesh);

const lavaCore = new THREE.Mesh(
  new THREE.SphereGeometry(0.55, 16, 16),
  new THREE.MeshBasicMaterial({ color: 0xff5722 })
);
lavaCore.position.set(1.2, 0.4, -1.0);
forgeGroup.add(lavaCore);

const forgeLight = new THREE.PointLight(0xff6b2b, 7, 13);
forgeLight.position.set(1.2, 1.6, -1.0);
forgeGroup.add(forgeLight);

// Forge Rising Sparks
const sparkCount = 60;
const sparkPos = new Float32Array(sparkCount * 3);
for (let i = 0; i < sparkCount; i++) {
  sparkPos[i * 3] = (Math.random() - 0.5) * 2.2;
  sparkPos[i * 3 + 1] = Math.random() * 3.5;
  sparkPos[i * 3 + 2] = (Math.random() - 0.5) * 2.2;
}
const sparkGeo = new THREE.BufferGeometry();
sparkGeo.setAttribute('position', new THREE.BufferAttribute(sparkPos, 3));
const forgeSparks = new THREE.Points(
  sparkGeo,
  new THREE.PointsMaterial({ color: 0xff9f43, size: 0.16, transparent: true, blending: THREE.AdditiveBlending })
);
forgeGroup.add(forgeSparks);
townGroup.add(forgeGroup);

// Left: Zindan Portalı (Swirling Vortex GLSL Shader + Blue/Violet Light)
const portalGroup = new THREE.Group();
portalGroup.position.set(-7.5, 0, -1.0);

const pillarL = new THREE.Mesh(new THREE.BoxGeometry(0.7, 3.8, 0.7), new THREE.MeshStandardMaterial({ color: 0x1e1b2e }));
pillarL.position.set(-1.6, 1.9, 0);
const pillarR = pillarL.clone();
pillarR.position.set(1.6, 1.9, 0);
portalGroup.add(pillarL, pillarR);

const portalMat = new THREE.ShaderMaterial({
  transparent: true,
  side: THREE.DoubleSide,
  uniforms: { uTime: { value: 0 } },
  vertexShader: `
    varying vec2 vUv;
    void main() {
      vUv = uv;
      gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
    }
  `,
  fragmentShader: `
    uniform float uTime;
    varying vec2 vUv;
    void main() {
      vec2 p = vUv * 2.0 - 1.0;
      float r = length(p);
      float a = atan(p.y, p.x);
      float swirl = sin(r * 10.0 - uTime * 5.0 + a * 3.0);
      float ring = smoothstep(1.0, 0.25, r);
      vec3 c1 = vec3(0.22, 0.74, 0.98);
      vec3 c2 = vec3(0.66, 0.33, 0.97);
      vec3 col = mix(c2, c1, swirl * 0.5 + 0.5);
      gl_FragColor = vec4(col * 1.4, ring * (0.65 + 0.35 * swirl));
    }
  `,
});
const portalDisc = new THREE.Mesh(new THREE.CircleGeometry(1.45, 36), portalMat);
portalDisc.position.y = 1.9;
portalDisc.rotation.y = Math.PI / 4;
portalGroup.add(portalDisc);

const portalLight = new THREE.PointLight(0x38bdf8, 8, 14);
portalLight.position.set(0, 2.2, 0.5);
portalGroup.add(portalLight);
townGroup.add(portalGroup);

// ================= 2. 3D CRYSTAL CAVERN DUNGEON =================
const dungeonFloor = new THREE.Mesh(
  new THREE.PlaneGeometry(42, 42),
  new THREE.MeshStandardMaterial({
    map: createStoneTexture('#12101f', '#07060d'),
    roughness: 0.72,
    metalness: 0.22,
  })
);
dungeonFloor.rotation.x = -Math.PI / 2;
dungeonGroup.add(dungeonFloor);

// Glowing Blue Arcane Rune Bridge
const bridgeMesh = new THREE.Mesh(
  new THREE.BoxGeometry(10, 0.22, 3.2),
  new THREE.MeshStandardMaterial({
    color: 0x0ea5e9,
    emissive: 0x38bdf8,
    emissiveIntensity: 1.4,
    transparent: true,
    opacity: 0.78,
  })
);
bridgeMesh.position.set(-1.5, 0.12, 0);
dungeonGroup.add(bridgeMesh);

// 3D Glowing Crystal Clusters
function addCrystalCluster(x, z, color) {
  const cg = new THREE.Group();
  const mat = new THREE.MeshStandardMaterial({
    color,
    emissive: color,
    emissiveIntensity: 1.3,
    roughness: 0.2,
  });
  for (let i = 0; i < 3; i++) {
    const shard = new THREE.Mesh(new THREE.ConeGeometry(0.35, 1.4 + i * 0.5, 5), mat);
    shard.position.set((i - 1) * 0.45, 0.7, (i % 2) * 0.3);
    shard.rotation.z = (i - 1) * 0.25;
    cg.add(shard);
  }
  const light = new THREE.PointLight(color, 4.5, 10);
  light.position.y = 1.5;
  cg.add(light);
  cg.position.set(x, 0, z);
  dungeonGroup.add(cg);
}
addCrystalCluster(-8, -5, 0x9333ea);
addCrystalCluster(-7, 6, 0x22d3ee);
addCrystalCluster(2, -7, 0x38bdf8);
addCrystalCluster(8, 7, 0xa855f7);

// 3D Ancient Rune Golem Boss + 4 Mana Pillars
const bossGroup = new THREE.Group();
bossGroup.position.set(6.5, 0, 0);
const golemMat = new THREE.MeshStandardMaterial({ color: 0x475569, roughness: 0.45, metalness: 0.35, emissive: 0x0f172a, emissiveIntensity: 0.6 });
const runeMat = new THREE.MeshBasicMaterial({ color: 0x22d3ee });

const golemTorso = new THREE.Mesh(new THREE.BoxGeometry(2.1, 2.3, 1.5), golemMat);
golemTorso.position.y = 2.0;
const golemCore = new THREE.Mesh(new THREE.OctahedronGeometry(0.55), runeMat);
golemCore.position.set(-0.95, 2.1, 0);
const golemHead = new THREE.Mesh(new THREE.BoxGeometry(1.0, 0.9, 1.0), golemMat);
golemHead.position.y = 3.6;
const golemEyes = new THREE.Mesh(new THREE.BoxGeometry(0.6, 0.16, 1.04), runeMat);
golemEyes.position.y = 3.65;
bossGroup.add(golemTorso, golemCore, golemHead, golemEyes);

const bossLight = new THREE.PointLight(0x22d3ee, 6, 12);
bossLight.position.set(0, 2.5, 0);
bossGroup.add(bossLight);
dungeonGroup.add(bossGroup);

// 4 Mana Pillars
const pillarCoords = [[4, -3.5], [9, -3.5], [4, 3.5], [9, 3.5]];
for (const [px, pz] of pillarCoords) {
  const p = new THREE.Mesh(
    new THREE.CylinderGeometry(0.32, 0.45, 2.8, 6),
    new THREE.MeshStandardMaterial({ color: 0x1e293b, emissive: 0x0ea5e9, emissiveIntensity: 0.9 })
  );
  p.position.set(px, 1.4, pz);
  dungeonGroup.add(p);
}

// ================= 3. 3D HERO (hero.glb) + DUAL-COLOR TRAIL =================
const heroGroup = new THREE.Group();
heroGroup.position.set(0, 0, 4.5);
scene.add(heroGroup);

const heroAura = new THREE.Mesh(
  new THREE.RingGeometry(0.75, 0.95, 32),
  new THREE.MeshBasicMaterial({ color: 0xc084fc, side: THREE.DoubleSide })
);
heroAura.rotation.x = -Math.PI / 2;
heroAura.position.y = 0.05;
heroGroup.add(heroAura);

const loader = new GLTFLoader();
loader.load('assets/hero.glb', (gltf) => {
  const model = gltf.scene;
  model.scale.set(1.35, 1.35, 1.35);
  model.traverse((n) => {
    if (n.isMesh) {
      n.castShadow = true;
      n.receiveShadow = true;
    }
  });
  heroGroup.add(model);
});

// Giant 3D Lava & Lightning Rune Battleaxe (Kaos Şövalyesi)
const axeGroup = new THREE.Group();
axeGroup.position.set(0.68, 1.15, 0.35);
axeGroup.rotation.set(0.35, 0, -0.35);
const axeShaft = new THREE.Mesh(
  new THREE.CylinderGeometry(0.05, 0.06, 2.2, 8),
  new THREE.MeshStandardMaterial({ color: 0x334155, metalness: 0.8 })
);
const axeBladeMat = new THREE.MeshStandardMaterial({
  color: 0xff5722,
  emissive: 0xff4500,
  emissiveIntensity: 1.4,
  metalness: 0.5,
  roughness: 0.25,
});
const axeBladeL = new THREE.Mesh(new THREE.BoxGeometry(0.55, 0.72, 0.1), axeBladeMat);
axeBladeL.position.set(-0.28, 0.78, 0);
const axeBladeR = axeBladeL.clone();
axeBladeR.position.set(0.28, 0.78, 0);
const axeLightningCore = new THREE.Mesh(
  new THREE.OctahedronGeometry(0.16),
  new THREE.MeshBasicMaterial({ color: 0x38bdf8 })
);
axeLightningCore.position.set(0, 0.8, 0);
axeGroup.add(axeShaft, axeBladeL, axeBladeR, axeLightningCore);
heroGroup.add(axeGroup);

// Orbiting Dual-Color (Orange + Purple) Particle Aura around Hero
const orbitCount = 24;
const orbitPos = new Float32Array(orbitCount * 3);
const orbitCol = new Float32Array(orbitCount * 3);
for (let i = 0; i < orbitCount; i++) {
  const a = (Math.PI * 2 / orbitCount) * i;
  orbitPos[i * 3] = Math.cos(a) * 1.1;
  orbitPos[i * 3 + 1] = 0.4 + (i % 4) * 0.4;
  orbitPos[i * 3 + 2] = Math.sin(a) * 1.1;
  const isOrange = i % 2 === 0;
  orbitCol[i * 3] = isOrange ? 1.0 : 0.72;
  orbitCol[i * 3 + 1] = isOrange ? 0.45 : 0.25;
  orbitCol[i * 3 + 2] = isOrange ? 0.1 : 0.98;
}
const orbitGeo = new THREE.BufferGeometry();
orbitGeo.setAttribute('position', new THREE.BufferAttribute(orbitPos, 3));
orbitGeo.setAttribute('color', new THREE.BufferAttribute(orbitCol, 3));
const orbitAura = new THREE.Points(
  orbitGeo,
  new THREE.PointsMaterial({ size: 0.2, vertexColors: true, transparent: true, blending: THREE.AdditiveBlending })
);
heroGroup.add(orbitAura);

// Dual-Color (Purple + Gold) Particle Trail
const trailCount = 70;
const trailPositions = new Float32Array(trailCount * 3);
const trailColors = new Float32Array(trailCount * 3);
for (let i = 0; i < trailCount; i++) {
  trailPositions[i * 3 + 1] = -99;
  const isGold = i % 2 === 0;
  trailColors[i * 3] = isGold ? 1.0 : 0.72;
  trailColors[i * 3 + 1] = isGold ? 0.82 : 0.32;
  trailColors[i * 3 + 2] = isGold ? 0.25 : 0.98;
}
const trailGeo = new THREE.BufferGeometry();
trailGeo.setAttribute('position', new THREE.BufferAttribute(trailPositions, 3));
trailGeo.setAttribute('color', new THREE.BufferAttribute(trailColors, 3));
const trailPoints = new THREE.Points(
  trailGeo,
  new THREE.PointsMaterial({ size: 0.24, vertexColors: true, transparent: true, blending: THREE.AdditiveBlending })
);
scene.add(trailPoints);
let trailHead = 0;

// ================= 4. INPUT, COMBAT, 3D VFX, ENEMIES & PROGRESSION =================
const keys = {};
let joyVec = new THREE.Vector2(0, 0);
const activeVfx = []; // { mesh, life, maxLife, update(dt) }
const activeProjectiles = []; // { mesh, vel, dmg, fromPlayer, life }
const dungeonEnemies = []; // { mesh, hp, maxHp, speed, atkCd, dead }

function spawnDungeonEnemies() {
  for (const e of dungeonEnemies) dungeonGroup.remove(e.mesh);
  dungeonEnemies.length = 0;

  const spots = [[-2, -4], [-1, 4], [2, -2.5], [2.5, 3]];
  for (let i = 0; i < spots.length; i++) {
    const isKnight = i >= 2;
    const g = new THREE.Group();
    const body = new THREE.Mesh(
      new THREE.BoxGeometry(isKnight ? 0.9 : 0.65, isKnight ? 1.5 : 1.0, isKnight ? 0.7 : 0.65),
      new THREE.MeshStandardMaterial({
        color: isKnight ? 0x1e1b2e : 0x3b0764,
        emissive: isKnight ? 0x991b1b : 0x6b21a8,
        emissiveIntensity: 0.7,
      })
    );
    body.position.y = isKnight ? 0.75 : 0.5;
    const eyes = new THREE.Mesh(
      new THREE.BoxGeometry(0.4, 0.12, 0.72),
      new THREE.MeshBasicMaterial({ color: isKnight ? 0xff4d4d : 0xfbbf24 })
    );
    eyes.position.y = isKnight ? 1.25 : 0.85;
    g.add(body, eyes);
    g.position.set(spots[i][0], 0, spots[i][1]);
    dungeonGroup.add(g);
    dungeonEnemies.push({
      mesh: g,
      hp: (isKnight ? 1800 : 950) * state.stage,
      maxHp: (isKnight ? 1800 : 950) * state.stage,
      speed: isKnight ? 2.1 : 3.0,
      atkCd: 1.0 + Math.random(),
      dead: false,
    });
  }
}

function gainRewards(goldAmt, xpAmt, diamondAmt = 0) {
  state.gold += goldAmt;
  state.diamonds += diamondAmt;
  state.xp += xpAmt;
  while (state.xp >= state.xpToNext) {
    state.xp -= state.xpToNext;
    state.level++;
    state.maxHp += 15;
    state.hp = state.maxHp;
    spawnFloatingDamage(heroGroup.position.clone().add(new THREE.Vector3(0, 3.0, 0)), `SEVİYE ${state.level}!`, true);
  }
  document.getElementById('gold-pill').textContent = `🪙 ${state.gold.toLocaleString()} Altın`;
  document.getElementById('diamond-pill').textContent = `💎 ${state.diamonds.toLocaleString()} Elmas`;
  document.getElementById('hero-lvl').textContent = `L${state.level}`;
  document.getElementById('xp-fill').style.width = `${(state.xp / state.xpToNext) * 100}%`;
  saveProgress();
}

function damageHero(amount) {
  if (state.invulnTimer > 0 || state.hp <= 0) return;
  let rem = amount;
  if (state.shield > 0) {
    const abs = Math.min(state.shield, rem);
    state.shield -= abs;
    rem -= abs;
  }
  state.hp = Math.max(0, state.hp - rem);
  state.invulnTimer = 0.45;
  spawnFloatingDamage(heroGroup.position.clone().add(new THREE.Vector3(0, 2.2, 0)), `-${Math.round(rem)}`, false);
  if (state.hp <= 0) {
    document.getElementById('result-title').textContent = 'GÖLGE DÜŞTÜ';
    document.getElementById('result-desc').textContent = `Kat ${state.stage} • Kader Sığınağı'na dönüp iksir veya ekipman güçlendirmesi alabilirsin.`;
    document.getElementById('btn-result-next').style.display = 'none';
    document.getElementById('result-modal').classList.add('open');
  }
}

function spawnSlashArc(pos, rotY, colorHex) {
  const arc = new THREE.Mesh(
    new THREE.RingGeometry(1.1, 1.8, 16, 1, -Math.PI / 3, (Math.PI * 2) / 3),
    new THREE.MeshBasicMaterial({ color: colorHex, side: THREE.DoubleSide, transparent: true, opacity: 0.9 })
  );
  arc.rotation.x = -Math.PI / 2;
  arc.rotation.z = rotY - Math.PI / 2;
  arc.position.set(pos.x, 0.9, pos.z);
  scene.add(arc);
  activeVfx.push({
    mesh: arc,
    life: 0.22,
    maxLife: 0.22,
    update: (dt, p) => {
      p.mesh.scale.multiplyScalar(1 + dt * 3);
      p.mesh.material.opacity = p.life / p.maxLife;
    },
  });
}

function spawnShockwave(pos, colorHex, maxScale = 4.5) {
  const ring = new THREE.Mesh(
    new THREE.RingGeometry(0.6, 0.9, 28),
    new THREE.MeshBasicMaterial({ color: colorHex, side: THREE.DoubleSide, transparent: true, opacity: 0.9 })
  );
  ring.rotation.x = -Math.PI / 2;
  ring.position.set(pos.x, 0.2, pos.z);
  scene.add(ring);
  activeVfx.push({
    mesh: ring,
    life: 0.4,
    maxLife: 0.4,
    update: (dt, p) => {
      const t = 1 - p.life / p.maxLife;
      const s = 1 + t * maxScale;
      p.mesh.scale.set(s, s, s);
      p.mesh.material.opacity = p.life / p.maxLife;
    },
  });
}

function spawnProjectile(origin, dir, dmg, colorHex, fromPlayer) {
  const orb = new THREE.Mesh(
    new THREE.SphereGeometry(0.32, 10, 10),
    new THREE.MeshBasicMaterial({ color: colorHex })
  );
  orb.position.copy(origin);
  scene.add(orb);
  activeProjectiles.push({
    mesh: orb,
    vel: dir.clone().multiplyScalar(fromPlayer ? 14 : 7.5),
    dmg,
    fromPlayer,
    life: 2.2,
  });
}

function dealAreaDamage(center, radius, baseDmg) {
  if (state.sceneMode !== 'dungeon') return;
  const weaponMult = 1 + (state.weaponPlus - 1) * 0.18 + (state.level - 9) * 0.08;
  const dmg = Math.round(baseDmg * weaponMult);

  for (const e of dungeonEnemies) {
    if (!e.dead && e.mesh.position.distanceTo(center) <= radius) {
      e.hp -= dmg;
      spawnFloatingDamage(e.mesh.position.clone().add(new THREE.Vector3(0, 1.8, 0)), `${dmg}`, false);
      if (e.hp <= 0) {
        e.dead = true;
        dungeonGroup.remove(e.mesh);
        gainRewards(45, 25);
      }
    }
  }

  if (bossGroup.position.distanceTo(center) <= radius + 1.4 && state.bossHp > 0) {
    const isCrit = Math.random() < 0.45;
    const finalDmg = isCrit ? Math.round(dmg * 1.65) : dmg;
    state.bossHp = Math.max(0, state.bossHp - finalDmg);
    spawnFloatingDamage(
      bossGroup.position.clone().add(new THREE.Vector3(0, 3.0, 0)),
      isCrit ? `CRIT ${finalDmg.toLocaleString()}` : `${finalDmg.toLocaleString()}`,
      isCrit
    );
    document.getElementById('boss-hp-fill').style.width = `${(state.bossHp / state.bossMaxHp) * 100}%`;
    if (state.bossHp <= 0) {
      gainRewards(180, 90, 100);
      document.getElementById('result-title').textContent = `KAT ${state.stage} TEMİZLENDİ!`;
      document.getElementById('result-desc').textContent = 'Kadim Rün Golemi yenildi! +180 Altın, +100 Elmas ve +90 XP kazandın.';
      document.getElementById('btn-result-next').style.display = 'inline-flex';
      document.getElementById('result-modal').classList.add('open');
    }
  }
}

window.addEventListener('keydown', (e) => {
  keys[e.code] = true;
  if (!state.started) return;
  if (e.code === 'Space' || e.code === 'KeyJ') triggerAttack();
  if (e.code === 'ShiftLeft' || e.code === 'KeyK') triggerDash();
  if (e.code === 'KeyQ') triggerSkill('s1', 1850, 4);
  if (e.code === 'KeyE') triggerSkill('s2', 2640, 7);
  if (e.code === 'KeyR') triggerSkill('s3', 4820, 12);
});
window.addEventListener('keyup', (e) => { keys[e.code] = false; });

// Dynamic Left-Half Touch Thumbstick (appears wherever finger touches left half)
const leftZone = document.getElementById('left-touch-zone');
const joyEl = document.getElementById('touch-joystick');
const knobEl = document.getElementById('touch-knob');
let draggingJoy = false;
let joyOrigin = { x: 64, y: window.innerHeight - 170 };

function updateThumbstick(clientX, clientY) {
  const dx = clientX - joyOrigin.x;
  const dy = clientY - joyOrigin.y;
  const maxR = 30;
  const dist = Math.hypot(dx, dy);
  const cx = dist > maxR ? (dx / dist) * maxR : dx;
  const cy = dist > maxR ? (dy / dist) * maxR : dy;
  knobEl.style.transform = `translate(${cx}px, ${cy}px)`;
  joyVec.set(cx / maxR, cy / maxR);
}

leftZone.addEventListener('pointerdown', (e) => {
  draggingJoy = true;
  joyOrigin = { x: e.clientX, y: e.clientY };
  joyEl.style.left = `${e.clientX - 42}px`;
  joyEl.style.top = `${e.clientY - 42}px`;
  joyEl.style.bottom = 'auto';
  joyEl.classList.add('active');
  leftZone.setPointerCapture(e.pointerId);
  updateThumbstick(e.clientX, e.clientY);
});
leftZone.addEventListener('pointermove', (e) => {
  if (draggingJoy) updateThumbstick(e.clientX, e.clientY);
});
leftZone.addEventListener('pointerup', () => {
  draggingJoy = false;
  joyEl.classList.remove('active');
  knobEl.style.transform = '';
  joyVec.set(0, 0);
});
leftZone.addEventListener('pointercancel', () => {
  draggingJoy = false;
  joyEl.classList.remove('active');
  knobEl.style.transform = '';
  joyVec.set(0, 0);
});

// Object-Pooled Floating CRIT Numbers (Zero GC churn)
const dmgLayer = document.getElementById('damage-layer');
const dmgPool = Array.from({ length: 16 }, () => {
  const el = document.createElement('div');
  el.style.display = 'none';
  dmgLayer.appendChild(el);
  return el;
});
let dmgPoolIdx = 0;

function spawnFloatingDamage(worldPos, text, isCrit = false) {
  const v = worldPos.clone().project(camera);
  const x = (v.x * 0.5 + 0.5) * window.innerWidth;
  const y = (-v.y * 0.5 + 0.5) * window.innerHeight;
  const el = dmgPool[dmgPoolIdx];
  dmgPoolIdx = (dmgPoolIdx + 1) % dmgPool.length;
  el.className = isCrit ? 'dmg-float crit' : 'dmg-float';
  el.textContent = text;
  el.style.left = `${x}px`;
  el.style.top = `${y}px`;
  el.style.display = 'block';
  el.style.animation = 'none';
  void el.offsetWidth; // trigger reflow for animation restart
  el.style.animation = '';
  clearTimeout(el._hideTimer);
  el._hideTimer = setTimeout(() => { el.style.display = 'none'; }, 950);
}

function triggerAttack() {
  state.shakeTime = 0.16;
  state.shakeStrength = 0.35;
  const kit = CLASS_KITS[state.activeClassName] || CLASS_KITS['Kaos Şövalyesi'];
  spawnSlashArc(heroGroup.position, heroGroup.rotation.y, kit.col);
  if (state.sceneMode === 'dungeon') {
    const forward = new THREE.Vector3(Math.sin(heroGroup.rotation.y), 0, Math.cos(heroGroup.rotation.y));
    dealAreaDamage(heroGroup.position.clone().addScaledVector(forward, 1.4), 3.2, 1150);
  } else {
    spawnFloatingDamage(heroGroup.position.clone().add(new THREE.Vector3(0, 2.4, 0)), 'CRIT 3,105', true);
  }
}

function triggerDash() {
  if (state.cds.dash > 0) return;
  state.cds.dash = 2.0;
  state.dashTimer = 0.22;
  state.invulnTimer = 0.45;
  spawnShockwave(heroGroup.position, 0x67e8f9, 2.2);
}

function triggerSkill(slot, baseDmg, cdDuration) {
  if (state.cds[slot] > 0 || state.mp < 12) return;
  state.cds[slot] = cdDuration;
  state.mp = Math.max(0, state.mp - 12);
  state.shakeTime = 0.24;
  state.shakeStrength = 0.55;

  const forward = new THREE.Vector3(Math.sin(heroGroup.rotation.y), 0, Math.cos(heroGroup.rotation.y));
  if (slot === 's1') {
    const dir = state.sceneMode === 'dungeon'
      ? bossGroup.position.clone().sub(heroGroup.position).setY(0).normalize()
      : forward;
    spawnProjectile(heroGroup.position.clone().add(new THREE.Vector3(0, 1.2, 0)), dir, baseDmg, 0x38bdf8, true);
  } else if (slot === 's2') {
    spawnShockwave(heroGroup.position, 0xf97316, 4.5);
    dealAreaDamage(heroGroup.position, 4.5, baseDmg);
  } else if (slot === 's3') {
    const target = state.sceneMode === 'dungeon' ? bossGroup.position : heroGroup.position.clone().addScaledVector(forward, 3);
    spawnShockwave(target, 0xa855f7, 6.0);
    dealAreaDamage(target, 5.2, baseDmg);
  }
  if (state.sceneMode !== 'dungeon') {
    spawnFloatingDamage(heroGroup.position.clone().add(new THREE.Vector3(0, 2.6, 0)), `CRIT ${baseDmg.toLocaleString()}`, true);
  }
}

// Summon Golden Pillar + Hologram + Pity
function triggerSummon(tenPull = false) {
  const cost = tenPull ? 900 : 100;
  if (state.diamonds < cost) {
    document.getElementById('summon-title').textContent = 'YETERSİZ KADER ELMASI!';
    document.getElementById('summon-sub').textContent = `Gerekli: ${cost} Elmas (Mağazadan altınla elmas alabilirsin)`;
    document.getElementById('summon-banner').classList.add('visible');
    state.summonTimer = 2.2;
    return;
  }
  if (state.sceneMode !== 'town') toggleScene();
  state.diamonds -= cost;

  const pulls = tenPull ? 10 : 1;
  let picked = CLASSES[0];
  for (let i = 0; i < pulls; i++) {
    state.epicPity++;
    state.mythicPity++;
    if (state.mythicPity >= 120) {
      picked = CLASSES[0];
      state.mythicPity = 0;
      state.epicPity = 0;
    } else if (state.epicPity >= 50) {
      picked = CLASSES[3];
      state.epicPity = 0;
    } else {
      picked = CLASSES[Math.floor(Math.random() * CLASSES.length)];
    }
  }

  document.getElementById('diamond-pill').textContent = `💎 ${state.diamonds.toLocaleString()} Elmas`;
  document.getElementById('pity-info').textContent = `Epic Pity: ${state.epicPity}/50 • Mythic Pity: ${state.mythicPity}/120`;

  hologramMesh.material.color.setHex(picked.color);
  summonBeam.visible = true;
  hologramMesh.visible = true;
  state.summonTimer = 3.5;

  document.getElementById('summon-title').textContent = `${picked.name} ÇAĞRILDI!`;
  document.getElementById('summon-sub').textContent = picked.sub;
  document.getElementById('summon-banner').classList.add('visible');
  applyClassKit(picked.name.replace('MYTHIC ', '').replace('DESTANSI ', ''));
  state.shakeTime = 0.28;
  state.shakeStrength = 0.45;
}

function toggleScene() {
  state.sceneMode = state.sceneMode === 'town' ? 'dungeon' : 'town';
  const isDungeon = state.sceneMode === 'dungeon';
  townGroup.visible = !isDungeon;
  dungeonGroup.visible = isDungeon;
  heroGroup.position.set(isDungeon ? -5 : 0, 0, isDungeon ? 0 : 4.5);
  document.getElementById('boss-hud').classList.toggle('visible', isDungeon);
  document.getElementById('btn-scene').textContent = isDungeon ? 'KASABA' : 'ZİNDAN';
  document.getElementById('quest-text').textContent = isDungeon
    ? `Kat ${state.stage} • Kadim Rün Golemi'ni yen!`
    : 'Kader Sunağı\'nda Elmasla Sınıf Çek veya Zindana Gir!';

  if (isDungeon) {
    state.bossMaxHp = 10000 * state.stage;
    state.bossHp = state.bossMaxHp;
    state.hp = state.maxHp;
    document.getElementById('boss-hp-fill').style.width = '100%';
    spawnDungeonEnemies();
  }
}

// Title Screen & Modals Wiring
document.querySelectorAll('#starter-grid .starter-card').forEach((card) => {
  card.addEventListener('click', () => {
    document.querySelectorAll('#starter-grid .starter-card').forEach((c) => c.classList.remove('selected'));
    card.classList.add('selected');
    applyClassKit(card.dataset.class);
  });
});

document.getElementById('btn-enter-town').addEventListener('click', () => {
  state.started = true;
  document.getElementById('title-screen').classList.add('hidden');
});
document.getElementById('btn-quick-dungeon').addEventListener('click', () => {
  state.started = true;
  document.getElementById('title-screen').classList.add('hidden');
  if (state.sceneMode !== 'dungeon') toggleScene();
});

document.getElementById('btn-atk').addEventListener('click', triggerAttack);
document.getElementById('btn-dash').addEventListener('click', triggerDash);
document.getElementById('btn-s1').addEventListener('click', () => triggerSkill('s1', 1850, 4));
document.getElementById('btn-s2').addEventListener('click', () => triggerSkill('s2', 2640, 7));
document.getElementById('btn-s3').addEventListener('click', () => triggerSkill('s3', 4820, 12));
document.getElementById('btn-scene').addEventListener('click', toggleScene);

// Potions
document.getElementById('btn-pot-hp').addEventListener('click', () => {
  if (state.hpPots > 0 && state.hp < state.maxHp) {
    state.hpPots--;
    state.hp = Math.min(state.maxHp, state.hp + state.maxHp * 0.45);
    document.getElementById('pot-hp-cnt').textContent = state.hpPots;
    spawnFloatingDamage(heroGroup.position.clone().add(new THREE.Vector3(0, 2.5, 0)), '+CAN', true);
    saveProgress();
  }
});
document.getElementById('btn-pot-mp').addEventListener('click', () => {
  if (state.mpPots > 0) {
    state.mpPots--;
    state.shield += 60;
    document.getElementById('pot-mp-cnt').textContent = state.mpPots;
    spawnFloatingDamage(heroGroup.position.clone().add(new THREE.Vector3(0, 2.5, 0)), '+60 KALKAN', true);
    saveProgress();
  }
});

// Altar & Shop & Result Modals
const altarModal = document.getElementById('altar-modal');
const shopModal = document.getElementById('shop-modal');
const resultModal = document.getElementById('result-modal');

function renderAltarClasses() {
  const list = document.getElementById('altar-class-list');
  list.innerHTML = Object.keys(CLASS_KITS).map((name) => {
    const active = state.activeClassName === name;
    return `<div class="class-item"><span>${name}</span><button class="skill-btn ${active ? 'summon-btn' : 'portal-btn'}" style="height:28px;font-size:10px;" data-pick="${name}">${active ? 'AKTİF' : 'SEÇ'}</button></div>`;
  }).join('');
  list.querySelectorAll('[data-pick]').forEach((btn) => {
    btn.addEventListener('click', () => {
      applyClassKit(btn.dataset.pick);
      renderAltarClasses();
    });
  });
}

document.getElementById('btn-summon').addEventListener('click', () => { renderAltarClasses(); altarModal.classList.add('open'); });
document.getElementById('close-altar').addEventListener('click', () => altarModal.classList.remove('open'));
document.getElementById('btn-pull-1').addEventListener('click', () => { altarModal.classList.remove('open'); triggerSummon(false); });
document.getElementById('btn-pull-10').addEventListener('click', () => { altarModal.classList.remove('open'); triggerSummon(true); });

document.getElementById('btn-shop').addEventListener('click', () => shopModal.classList.add('open'));
document.getElementById('close-shop').addEventListener('click', () => shopModal.classList.remove('open'));
document.getElementById('buy-hp-pot').addEventListener('click', () => {
  if (state.gold >= 120) {
    state.gold -= 120; state.hpPots += 3;
    document.getElementById('pot-hp-cnt').textContent = state.hpPots;
    document.getElementById('gold-pill').textContent = `🪙 ${state.gold.toLocaleString()} Altın`;
    document.getElementById('shop-status').textContent = '+3 Can İksiri eklendi!';
    saveProgress();
  }
});
document.getElementById('buy-mp-pot').addEventListener('click', () => {
  if (state.gold >= 150) {
    state.gold -= 150; state.mpPots += 2;
    document.getElementById('pot-mp-cnt').textContent = state.mpPots;
    document.getElementById('gold-pill').textContent = `🪙 ${state.gold.toLocaleString()} Altın`;
    document.getElementById('shop-status').textContent = '+2 Kalkan İksiri eklendi!';
    saveProgress();
  }
});
document.getElementById('buy-armor').addEventListener('click', () => {
  if (state.gold >= 220) {
    state.gold -= 220; state.maxHp += 40; state.hp = state.maxHp;
    document.getElementById('gold-pill').textContent = `🪙 ${state.gold.toLocaleString()} Altın`;
    document.getElementById('shop-status').textContent = `Maksimum Can +40 arttı (${state.maxHp})!`;
    saveProgress();
  }
});
document.getElementById('buy-diamonds').addEventListener('click', () => {
  if (state.gold >= 400) {
    state.gold -= 400; state.diamonds += 150;
    document.getElementById('gold-pill').textContent = `🪙 ${state.gold.toLocaleString()} Altın`;
    document.getElementById('diamond-pill').textContent = `💎 ${state.diamonds.toLocaleString()} Elmas`;
    document.getElementById('shop-status').textContent = '+150 Kader Elması alındı!';
    saveProgress();
  }
});

document.getElementById('btn-result-next').addEventListener('click', () => {
  resultModal.classList.remove('open');
  state.stage++;
  state.bossMaxHp = 10000 * state.stage;
  state.bossHp = state.bossMaxHp;
  state.hp = state.maxHp;
  document.getElementById('boss-hp-fill').style.width = '100%';
  document.getElementById('quest-text').textContent = `Kat ${state.stage} • Kadim Rün Golemi'ni yen!`;
  spawnDungeonEnemies();
  saveProgress();
});
document.getElementById('btn-result-town').addEventListener('click', () => {
  resultModal.classList.remove('open');
  state.hp = state.maxHp;
  if (state.sceneMode === 'dungeon') toggleScene();
});

// Forge & Shadow Market Modals + 3D Raycaster Click
const forgeModal = document.getElementById('forge-modal');
const marketModal = document.getElementById('market-modal');

document.getElementById('forge-plus-label').textContent = `Seviye +${state.weaponPlus} / 15`;
document.getElementById('forge-atk-label').textContent = `ATK: ${145 + (state.weaponPlus - 1) * 25} (+25 ↑) • CRIT: ${28 + state.weaponPlus}%`;

document.getElementById('btn-forge').addEventListener('click', () => forgeModal.classList.add('open'));
document.getElementById('close-forge').addEventListener('click', () => forgeModal.classList.remove('open'));
document.getElementById('btn-market').addEventListener('click', () => marketModal.classList.add('open'));
document.getElementById('close-market').addEventListener('click', () => marketModal.classList.remove('open'));

document.getElementById('gem-ruby').addEventListener('click', () => {
  document.getElementById('gem-ruby').classList.add('active');
  document.getElementById('gem-sapphire').classList.remove('active');
  axeBladeMat.emissive.setHex(0xff4500);
});
document.getElementById('gem-sapphire').addEventListener('click', () => {
  document.getElementById('gem-sapphire').classList.add('active');
  document.getElementById('gem-ruby').classList.remove('active');
  axeBladeMat.emissive.setHex(0x38bdf8);
});

document.getElementById('btn-upgrade-weapon').addEventListener('click', () => {
  if (state.gold >= 250 && state.weaponPlus < 15) {
    state.gold -= 250;
    state.weaponPlus++;
    saveProgress();
    document.getElementById('gold-pill').textContent = `🪙 ${state.gold.toLocaleString()} Altın`;
    document.getElementById('forge-plus-label').textContent = `Seviye +${state.weaponPlus} / 15`;
    document.getElementById('forge-atk-label').textContent = `ATK: ${145 + (state.weaponPlus - 1) * 25} (+25 ↑) • CRIT: ${28 + state.weaponPlus}%`;
  }
});

document.getElementById('buy-reaper').addEventListener('click', () => {
  if (state.diamonds >= 300) {
    state.diamonds -= 300;
    saveProgress();
    document.getElementById('diamond-pill').textContent = `💎 ${state.diamonds.toLocaleString()} Elmas`;
    document.getElementById('market-status').textContent = 'Hiçlik Azraili Ruhu satın alındı!';
  }
});
document.getElementById('sell-soul').addEventListener('click', () => {
  state.diamonds += 270;
  saveProgress();
  document.getElementById('diamond-pill').textContent = `💎 ${state.diamonds.toLocaleString()} Elmas`;
  document.getElementById('market-status').textContent = '+270 Elmas kazanıldı (%10 pazar komisyonu kesildi).';
});

// Raycaster to click 3D Town Structures directly
const raycaster = new THREE.Raycaster();
const pointer = new THREE.Vector2();
canvas.addEventListener('pointerdown', (e) => {
  if (state.sceneMode !== 'town') return;
  pointer.x = (e.clientX / window.innerWidth) * 2 - 1;
  pointer.y = -(e.clientY / window.innerHeight) * 2 + 1;
  raycaster.setFromCamera(pointer, camera);
  if (raycaster.intersectObject(forgeGroup, true).length > 0) {
    forgeModal.classList.add('open');
  } else if (raycaster.intersectObject(marketGroup, true).length > 0) {
    marketModal.classList.add('open');
  } else if (raycaster.intersectObject(obeliskGroup, true).length > 0) {
    triggerSummon();
  } else if (raycaster.intersectObject(portalGroup, true).length > 0) {
    toggleScene();
  }
});

// Minimap + Animated SVG Liquid Waves
const mmCtx = document.getElementById('minimap-canvas').getContext('2d');
function updateHUDVisuals(t) {
  // Wave liquid paths & Cooldown Overlays
  const hpPct = (state.hp / state.maxHp) * 100;
  const mpPct = (state.mp / state.maxMp) * 100;
  const hpY = 25 + (100 - hpPct) * 0.6;
  const mpY = 25 + (100 - mpPct) * 0.6;
  const w1 = Math.sin(t * 4) * 7;
  const w2 = Math.cos(t * 3.5) * 7;
  document.getElementById('hp-wave-path').setAttribute('d', `M0,${hpY} Q30,${hpY + w1} 60,${hpY} T120,${hpY} L120,120 L0,120 Z`);
  document.getElementById('hp-wave-back').setAttribute('d', `M0,${hpY + 3} Q30,${hpY - w2} 60,${hpY + 3} T120,${hpY + 3} L120,120 L0,120 Z`);
  document.getElementById('mp-wave-path').setAttribute('d', `M0,${mpY} Q30,${mpY + w2} 60,${mpY} T120,${mpY} L120,120 L0,120 Z`);
  document.getElementById('mp-wave-back').setAttribute('d', `M0,${mpY + 3} Q30,${mpY - w1} 60,${mpY + 3} T120,${mpY + 3} L120,120 L0,120 Z`);
  document.getElementById('hp-orb-text').textContent = `${Math.round(hpPct)}%`;
  document.getElementById('mp-orb-text').textContent = `${Math.round(mpPct)}%`;
  document.getElementById('top-hp-bar').style.width = `${hpPct}%`;
  document.getElementById('top-mp-bar').style.width = `${mpPct}%`;
  state.mp = Math.min(state.maxMp, state.mp + 0.1);

  for (const k of ['dash', 's1', 's2', 's3']) {
    const el = document.getElementById(`cd-${k}`);
    if (state.cds[k] > 0) {
      el.textContent = state.cds[k].toFixed(1);
      el.classList.add('active');
    } else {
      el.classList.remove('active');
    }
  }

  // Minimap
  mmCtx.clearRect(0, 0, 86, 86);
  mmCtx.fillStyle = 'rgba(255,255,255,0.06)';
  mmCtx.fillRect(10, 10, 66, 66);
  const hx = 43 + heroGroup.position.x * 2.2;
  const hy = 43 + heroGroup.position.z * 2.2;
  mmCtx.fillStyle = '#38bdf8';
  mmCtx.beginPath(); mmCtx.arc(hx, hy, 4, 0, Math.PI * 2); mmCtx.fill();

  if (state.sceneMode === 'town') {
    mmCtx.fillStyle = '#c084fc'; mmCtx.fillRect(41, 41, 4, 4); // Obelisk
    mmCtx.fillStyle = '#f97316'; mmCtx.fillRect(43 + 7.5 * 2.2, 43 + 2 * 2.2, 4, 4); // Forge
    mmCtx.fillStyle = '#38bdf8'; mmCtx.fillRect(43 - 7.5 * 2.2, 43 - 1 * 2.2, 4, 4); // Portal
  } else {
    mmCtx.fillStyle = '#ef4444';
    mmCtx.beginPath(); mmCtx.arc(43 + 6.5 * 2.2, 43, 5, 0, Math.PI * 2); mmCtx.fill();
  }
}

// --- MAIN LOOP ---
const clock = new THREE.Clock();
function animate() {
  requestAnimationFrame(animate);
  const dt = Math.min(clock.getDelta(), 0.05);
  const elapsed = clock.elapsedTime;

  // Animate Town Obelisk, Vortex Shader, Forge Sparks
  ringPurple.rotation.z = elapsed * 0.9;
  ringGold.rotation.y = elapsed * 1.4;
  ringGold.rotation.x = Math.sin(elapsed) * 0.4;
  portalMat.uniforms.uTime.value = elapsed;
  summonBeamMat.uniforms.uTime.value = elapsed;
  forgeLight.intensity = 7.5 + Math.sin(elapsed * 14) * 1.5;
  orbitAura.rotation.y = elapsed * 2.2;
  for (let i = 0; i < torchLights.length; i++) {
    torchLights[i].intensity = 8.0 + Math.sin(elapsed * 10 + i * 2.1) * 1.2;
  }

  const sp = forgeSparks.geometry.attributes.position.array;
  for (let i = 0; i < sparkCount; i++) {
    sp[i * 3 + 1] += dt * 1.6;
    if (sp[i * 3 + 1] > 3.5) sp[i * 3 + 1] = 0.2;
  }
  forgeSparks.geometry.attributes.position.needsUpdate = true;

  // Summon Golden Beam fade
  if (state.summonTimer > 0) {
    state.summonTimer -= dt;
    summonBeamMat.uniforms.uOpacity.value = Math.min(1, state.summonTimer);
    hologramMesh.rotation.y += dt * 2.2;
    if (state.summonTimer <= 0) {
      summonBeam.visible = false;
      hologramMesh.visible = false;
      document.getElementById('summon-banner').classList.remove('visible');
    }
  }

  // Cooldowns & Timers
  if (state.invulnTimer > 0) state.invulnTimer -= dt;
  for (const k of ['dash', 's1', 's2', 's3']) {
    if (state.cds[k] > 0) state.cds[k] = Math.max(0, state.cds[k] - dt);
  }

  // Update 3D VFX
  for (let i = activeVfx.length - 1; i >= 0; i--) {
    const p = activeVfx[i];
    p.life -= dt;
    p.update(dt, p);
    if (p.life <= 0) {
      scene.remove(p.mesh);
      activeVfx.splice(i, 1);
    }
  }

  // Update 3D Projectiles
  for (let i = activeProjectiles.length - 1; i >= 0; i--) {
    const pr = activeProjectiles[i];
    pr.life -= dt;
    pr.mesh.position.addScaledVector(pr.vel, dt);
    let hit = false;
    if (pr.fromPlayer) {
      if (state.sceneMode === 'dungeon' && pr.mesh.position.distanceTo(bossGroup.position) < 2.0) {
        dealAreaDamage(pr.mesh.position, 2.2, pr.dmg);
        spawnShockwave(pr.mesh.position, 0x38bdf8, 2.5);
        hit = true;
      }
    } else if (pr.mesh.position.distanceTo(heroGroup.position) < 1.2) {
      damageHero(pr.dmg);
      hit = true;
    }
    if (hit || pr.life <= 0) {
      scene.remove(pr.mesh);
      activeProjectiles.splice(i, 1);
    }
  }

  // Hero Movement (Dash + Isometric WASD + Touch Joystick)
  if (state.dashTimer > 0) {
    state.dashTimer -= dt;
    const forward = new THREE.Vector3(Math.sin(heroGroup.rotation.y), 0, Math.cos(heroGroup.rotation.y));
    heroGroup.position.addScaledVector(forward, 16.0 * dt);
    heroGroup.position.x = THREE.MathUtils.clamp(heroGroup.position.x, -14, 14);
    heroGroup.position.z = THREE.MathUtils.clamp(heroGroup.position.z, -14, 14);
  } else if (state.started) {
    let ix = (keys['KeyD'] || keys['ArrowRight'] ? 1 : 0) - (keys['KeyA'] || keys['ArrowLeft'] ? 1 : 0) + joyVec.x;
    let iy = (keys['KeyS'] || keys['ArrowDown'] ? 1 : 0) - (keys['KeyW'] || keys['ArrowUp'] ? 1 : 0) + joyVec.y;
    if (Math.abs(ix) > 0.05 || Math.abs(iy) > 0.05) {
      const vx = ix + iy;
      const vz = iy - ix;
      const dir = new THREE.Vector3(vx, 0, vz).normalize();
      heroGroup.position.addScaledVector(dir, 6.4 * dt);
      heroGroup.position.x = THREE.MathUtils.clamp(heroGroup.position.x, -14, 14);
      heroGroup.position.z = THREE.MathUtils.clamp(heroGroup.position.z, -14, 14);
      heroGroup.rotation.y = Math.atan2(dir.x, dir.z);

      const tp = trailPoints.geometry.attributes.position.array;
      tp[trailHead * 3] = heroGroup.position.x + (Math.random() - 0.5) * 0.3;
      tp[trailHead * 3 + 1] = 0.4 + Math.random() * 0.4;
      tp[trailHead * 3 + 2] = heroGroup.position.z + (Math.random() - 0.5) * 0.3;
      trailHead = (trailHead + 1) % trailCount;
      trailPoints.geometry.attributes.position.needsUpdate = true;
    }
  }

  // Dungeon Enemies & Boss AI
  if (state.sceneMode === 'dungeon' && state.started && state.hp > 0) {
    golemCore.rotation.y = elapsed * 2.0;
    bossGroup.position.y = Math.sin(elapsed * 2) * 0.12;

    for (const e of dungeonEnemies) {
      if (e.dead) continue;
      const toHero = heroGroup.position.clone().sub(e.mesh.position).setY(0);
      const dist = toHero.length();
      if (dist > 1.4) {
        e.mesh.position.addScaledVector(toHero.normalize(), e.speed * dt);
      } else {
        e.atkCd -= dt;
        if (e.atkCd <= 0) {
          e.atkCd = 1.6;
          damageHero(8 * state.stage);
        }
      }
    }

    if (state.bossHp > 0) {
      state.bossAttackCd -= dt;
      if (state.bossAttackCd <= 0) {
        state.bossAttackCd = 2.8;
        const dir = heroGroup.position.clone().sub(bossGroup.position).setY(0).normalize();
        spawnProjectile(bossGroup.position.clone().add(new THREE.Vector3(0, 1.5, 0)), dir, 14 * state.stage, 0xff4d4d, false);
        spawnShockwave(bossGroup.position, 0x22d3ee, 3.5);
      }
    }
  }

  // Smooth Camera Follow + Screen Shake
  const desiredCam = heroGroup.position.clone().add(camOffset);
  if (state.shakeTime > 0) {
    state.shakeTime -= dt;
    desiredCam.x += (Math.random() - 0.5) * state.shakeStrength;
    desiredCam.y += (Math.random() - 0.5) * state.shakeStrength;
  }
  camera.position.lerp(desiredCam, 0.12);
  camera.lookAt(heroGroup.position.x, 1.0, heroGroup.position.z);

  updateHUDVisuals(elapsed);
  composer.render();
}

window.addEventListener('resize', () => {
  aspect = window.innerWidth / window.innerHeight;
  camera.left = (-frustumSize * aspect) / 2;
  camera.right = (frustumSize * aspect) / 2;
  camera.top = frustumSize / 2;
  camera.bottom = -frustumSize / 2;
  camera.updateProjectionMatrix();
  renderer.setSize(window.innerWidth, window.innerHeight);
  composer.setSize(window.innerWidth, window.innerHeight);
});

animate();
