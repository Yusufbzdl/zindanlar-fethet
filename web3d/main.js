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
  sceneMode: 'town', // 'town' | 'dungeon'
  diamonds: saved.diamonds ?? 1200,
  gold: saved.gold ?? 2506,
  weaponPlus: saved.weaponPlus ?? 1,
  activeClassName: saved.activeClassName ?? 'KAOS ŞÖVALYESİ',
  hp: 100,
  maxHp: 100,
  mp: 100,
  maxMp: 100,
  bossHp: 10000,
  bossMaxHp: 10000,
  shakeTime: 0,
  shakeStrength: 0,
  summonTimer: 0,
};

function saveProgress() {
  try {
    localStorage.setItem(SAVE_KEY, JSON.stringify({
      diamonds: state.diamonds,
      gold: state.gold,
      weaponPlus: state.weaponPlus,
      activeClassName: state.activeClassName,
    }));
  } catch {}
}

document.getElementById('gold-pill').textContent = `🪙 ${state.gold.toLocaleString()} Altın`;
document.getElementById('diamond-pill').textContent = `💎 ${state.diamonds.toLocaleString()} Elmas`;
document.getElementById('hero-class-label').textContent = state.activeClassName;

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

// ================= 4. INPUT, COMBAT, SUMMON & SCENE SWITCH =================
const keys = {};
let joyVec = new THREE.Vector2(0, 0);
window.addEventListener('keydown', (e) => {
  keys[e.code] = true;
  if (e.code === 'Space' || e.code === 'KeyJ') triggerAttack();
  if (e.code === 'KeyQ') triggerSkill('Buz Mızrağı', 1850);
  if (e.code === 'KeyE') triggerSkill('Alevli Kasırga', 2640);
  if (e.code === 'KeyR') triggerSkill('Meteor Çağrısı', 4820);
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
  const targetPos = state.sceneMode === 'dungeon'
    ? bossGroup.position.clone().add(new THREE.Vector3(0, 2.8, 0))
    : heroGroup.position.clone().add(new THREE.Vector3(0, 2.4, 0));
  const isCrit = Math.random() < 0.45;
  const dmg = isCrit ? 3105 + Math.floor(Math.random() * 1800) : 950 + Math.floor(Math.random() * 450);
  spawnFloatingDamage(targetPos, isCrit ? `CRIT ${dmg.toLocaleString()}` : `${dmg}`, isCrit);

  if (state.sceneMode === 'dungeon') {
    state.bossHp = Math.max(0, state.bossHp - dmg);
    if (state.bossHp <= 0) state.bossHp = state.bossMaxHp;
    document.getElementById('boss-hp-fill').style.width = `${(state.bossHp / state.bossMaxHp) * 100}%`;
  }
}

function triggerSkill(name, baseDmg) {
  state.mp = Math.max(10, state.mp - 12);
  state.shakeTime = 0.24;
  state.shakeStrength = 0.55;
  const targetPos = state.sceneMode === 'dungeon'
    ? bossGroup.position.clone().add(new THREE.Vector3(0, 3.2, 0))
    : heroGroup.position.clone().add(new THREE.Vector3(0, 2.6, 0));
  spawnFloatingDamage(targetPos, `CRIT ${baseDmg.toLocaleString()}`, true);
  if (state.sceneMode === 'dungeon') {
    state.bossHp = Math.max(0, state.bossHp - baseDmg);
    if (state.bossHp <= 0) state.bossHp = state.bossMaxHp;
    document.getElementById('boss-hp-fill').style.width = `${(state.bossHp / state.bossMaxHp) * 100}%`;
  }
}

// Summon Golden Pillar + Hologram
function triggerSummon() {
  if (state.sceneMode !== 'town') toggleScene();
  if (state.diamonds < 100) state.diamonds = 1200;
  state.diamonds -= 100;
  document.getElementById('diamond-pill').textContent = `💎 ${state.diamonds.toLocaleString()} Elmas`;

  const picked = CLASSES[Math.floor(Math.random() * CLASSES.length)];
  hologramMesh.material.color.setHex(picked.color);
  summonBeam.visible = true;
  hologramMesh.visible = true;
  state.summonTimer = 3.5;

  document.getElementById('summon-title').textContent = `${picked.name} ÇAĞRILDI!`;
  document.getElementById('summon-sub').textContent = picked.sub;
  document.getElementById('summon-banner').classList.add('visible');
  state.activeClassName = picked.name.replace('MYTHIC ', '').replace('DESTANSI ', '');
  document.getElementById('hero-class-label').textContent = state.activeClassName;
  saveProgress();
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
  document.getElementById('btn-scene').textContent = isDungeon ? '🏰 KASABAYA DÖN' : '🌀 ZİNDAN PORTALI';
  document.getElementById('quest-text').textContent = isDungeon
    ? 'Kadim Rün Golemi\'ni yen! (Boşluk/Q/E/R ile saldır)'
    : 'Kader Sunağı\'nda Elmasla Sınıf Çek veya Zindan Portalına Gir!';
}

document.getElementById('btn-atk').addEventListener('click', triggerAttack);
document.getElementById('btn-s1').addEventListener('click', () => triggerSkill('Buz Mızrağı', 1850));
document.getElementById('btn-s2').addEventListener('click', () => triggerSkill('Alevli Kasırga', 2640));
document.getElementById('btn-s3').addEventListener('click', () => triggerSkill('Meteor Çağrısı', 4820));
document.getElementById('btn-summon').addEventListener('click', triggerSummon);
document.getElementById('btn-scene').addEventListener('click', toggleScene);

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
  // Wave liquid paths
  const hpY = 25 + (100 - state.hp) * 0.6;
  const mpY = 25 + (100 - state.mp) * 0.6;
  const w1 = Math.sin(t * 4) * 7;
  const w2 = Math.cos(t * 3.5) * 7;
  document.getElementById('hp-wave-path').setAttribute('d', `M0,${hpY} Q30,${hpY + w1} 60,${hpY} T120,${hpY} L120,120 L0,120 Z`);
  document.getElementById('hp-wave-back').setAttribute('d', `M0,${hpY + 3} Q30,${hpY - w2} 60,${hpY + 3} T120,${hpY + 3} L120,120 L0,120 Z`);
  document.getElementById('mp-wave-path').setAttribute('d', `M0,${mpY} Q30,${mpY + w2} 60,${mpY} T120,${mpY} L120,120 L0,120 Z`);
  document.getElementById('mp-wave-back').setAttribute('d', `M0,${mpY + 3} Q30,${mpY - w1} 60,${mpY + 3} T120,${mpY + 3} L120,120 L0,120 Z`);
  document.getElementById('hp-orb-text').textContent = `${Math.round(state.hp)}%`;
  document.getElementById('mp-orb-text').textContent = `${Math.round(state.mp)}%`;
  state.mp = Math.min(100, state.mp + 0.08);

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

  // Hero Movement (Isometric WASD + Touch Joystick)
  let ix = (keys['KeyD'] || keys['ArrowRight'] ? 1 : 0) - (keys['KeyA'] || keys['ArrowLeft'] ? 1 : 0) + joyVec.x;
  let iy = (keys['KeyS'] || keys['ArrowDown'] ? 1 : 0) - (keys['KeyW'] || keys['ArrowUp'] ? 1 : 0) + joyVec.y;
  if (Math.abs(ix) > 0.05 || Math.abs(iy) > 0.05) {
    // Convert screen X/Y to isometric XZ
    const vx = ix + iy;
    const vz = iy - ix;
    const dir = new THREE.Vector3(vx, 0, vz).normalize();
    heroGroup.position.addScaledVector(dir, 6.2 * dt);
    heroGroup.position.x = THREE.MathUtils.clamp(heroGroup.position.x, -14, 14);
    heroGroup.position.z = THREE.MathUtils.clamp(heroGroup.position.z, -14, 14);
    heroGroup.rotation.y = Math.atan2(dir.x, dir.z);

    // Emit dual-color particle trail
    const tp = trailPoints.geometry.attributes.position.array;
    tp[trailHead * 3] = heroGroup.position.x + (Math.random() - 0.5) * 0.3;
    tp[trailHead * 3 + 1] = 0.4 + Math.random() * 0.4;
    tp[trailHead * 3 + 2] = heroGroup.position.z + (Math.random() - 0.5) * 0.3;
    trailHead = (trailHead + 1) % trailCount;
    trailPoints.geometry.attributes.position.needsUpdate = true;
  }

  // Boss idle hover
  if (state.sceneMode === 'dungeon') {
    golemCore.rotation.y = elapsed * 2.0;
    bossGroup.position.y = Math.sin(elapsed * 2) * 0.12;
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
