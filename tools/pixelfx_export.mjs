// 把 patch-gg/pixelfx（MIT）里挑好的特效导出成“均匀网格图集 + 精简 JSON”，
// 供游戏里的 scripts/core/pixelfx.gd 播放。
//
// 需要先用 Node 18+ 准备一份 pixelfx 源码（只需 src/ 和 tools/）：
//   git clone --depth 1 https://github.com/patch-gg/pixelfx <某个目录>
// 然后：
//   node tools/pixelfx_export.mjs <pixelfx 源码目录>
// 输出： assets/pixelfx/<name>.png + <name>.json，并在 tools/out/ 里放一张预览图。

import { pathToFileURL, fileURLToPath } from "node:url";
import { join, dirname, resolve } from "node:path";
import fs from "node:fs";

const here = dirname(fileURLToPath(import.meta.url));
const projectRoot = resolve(here, "..");
const OUT_DIR = join(projectRoot, "assets", "pixelfx");
const PREVIEW_DIR = join(projectRoot, "tools", "out");

// 我们真正要用到的特效。maxFrames 是截断到前 N 帧（原特效尾巴太长），
// step 是每隔几帧取一帧（大图集降内存），offset 可微调锚点（像素）。
const LIST = [
	{ name: "hit_spark", id: "impacts/hit-spark", maxFrames: 13 },
	{ name: "crit_hit", id: "impacts/crit-hit", maxFrames: 24 },
	{ name: "slash", id: "melee/sword-slash" },
	{ name: "cleave", id: "melee/heavy-cleave", maxFrames: 36 },
	{ name: "thrust", id: "melee/thrust" },
	{ name: "explosion", id: "explosions/small-explosion", maxFrames: 40 },
	{ name: "zap", id: "lightning/zap-hit" },
	{ name: "poof", id: "spawn/poof", maxFrames: 34 },
	{ name: "collect", id: "pickups/collect-burst", maxFrames: 26 },
	{ name: "heal", id: "holy/heal", maxFrames: 50 },
	{ name: "slam", id: "impacts/ground-slam", maxFrames: 46 },
	{ name: "portal", id: "spawn/spawn-portal", maxFrames: 78 },
	{ name: "firework", id: "explosions/firework-burst", step: 2 },
	{ name: "thunder", id: "lightning/thunderclap", maxFrames: 36 },
];

const srcDir = resolve(process.argv[2] ?? "");
if (!process.argv[2] || !fs.existsSync(join(srcDir, "tools", "lib", "fxlib.mjs"))) {
	console.error("usage: node tools/pixelfx_export.mjs <pixelfx-src-dir>");
	process.exit(1);
}

const lib = await import(pathToFileURL(join(srcDir, "tools", "lib", "fxlib.mjs")).href);
const { encodePNG } = await import(pathToFileURL(join(srcDir, "tools", "lib", "png.mjs")).href);

fs.mkdirSync(OUT_DIR, { recursive: true });
fs.mkdirSync(PREVIEW_DIR, { recursive: true });

const round = Math.round;

function cropCopy(dst, dstW, src, srcW, srcH, sx, sy, sw, sh, dx, dy) {
	for (let y = 0; y < sh; y++) {
		for (let x = 0; x < sw; x++) {
			const si = ((sy + y) * srcW + (sx + x)) * 4, di = ((dy + y) * dstW + (dx + x)) * 4;
			dst[di] = src[si]; dst[di + 1] = src[si + 1]; dst[di + 2] = src[si + 2]; dst[di + 3] = src[si + 3];
		}
	}
}

// 从图集里抽几帧，2 倍最近邻放大铺在深色底上，方便用肉眼看导出的帧
function previewStrip(atlas, atlasW, fw, fh, atlasCols, picks, bg = [26, 19, 39, 255]) {
	const z = 2, pad = 4, cols = Math.min(picks.length, 6);
	const rows = Math.ceil(picks.length / cols);
	const pW = cols * (fw * z + pad) + pad, pH = rows * (fh * z + pad) + pad;
	const img = new Uint8ClampedArray(pW * pH * 4);
	for (let i = 0; i < pW * pH; i++) { img[i * 4] = bg[0]; img[i * 4 + 1] = bg[1]; img[i * 4 + 2] = bg[2]; img[i * 4 + 3] = 255; }
	picks.forEach((fi, k) => {
		const sx = (fi % atlasCols) * fw, sy = Math.floor(fi / atlasCols) * fh;
		const ox = pad + (k % cols) * (fw * z + pad), oy = pad + Math.floor(k / cols) * (fh * z + pad);
		for (let y = 0; y < fh; y++) for (let x = 0; x < fw; x++) {
			const si = ((sy + y) * atlasW + (sx + x)) * 4, a = atlas[si + 3] / 255;
			if (a <= 0) continue;
			for (let yy = 0; yy < z; yy++) for (let xx = 0; xx < z; xx++) {
				const di = ((oy + y * z + yy) * pW + (ox + x * z + xx)) * 4;
				img[di] = round(img[di] * (1 - a) + atlas[si] * a);
				img[di + 1] = round(img[di + 1] * (1 - a) + atlas[si + 1] * a);
				img[di + 2] = round(img[di + 2] * (1 - a) + atlas[si + 2] * a);
			}
		}
	});
	return { w: pW, h: pH, img };
}

let totalBytes = 0;
for (const e of LIST) {
	const fx = await lib.loadEffect(e.id);
	const meta = fx.meta;
	const r = lib.renderFrames(fx, { actor: false, seed: e.seed ?? 7, options: e.opts });
	const all = r.frames.map(f => f.clear);
	const step = e.step ?? 1;
	const limit = Math.min(all.length, e.maxFrames ?? all.length);
	const idx = [];
	for (let i = 0; i < limit; i += step) idx.push(i);
	const W = r.w, H = r.h;

	// 所有保留帧的并集包围盒（裁掉大块透明边）
	let x0 = W, y0 = H, x1 = 0, y1 = 0;
	for (const fi of idx) {
		const px = all[fi];
		for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
			if (px[(y * W + x) * 4 + 3] > 6) {
				if (x < x0) x0 = x; if (x > x1) x1 = x;
				if (y < y0) y0 = y; if (y > y1) y1 = y;
			}
		}
	}
	if (x1 < x0) { x0 = 0; y0 = 0; x1 = 0; y1 = 0; }
	x0 = Math.max(0, x0 - 1); y0 = Math.max(0, y0 - 1);
	x1 = Math.min(W - 1, x1 + 1); y1 = Math.min(H - 1, y1 + 1);
	const fw = x1 - x0 + 1, fh = y1 - y0 + 1;
	const cols = Math.max(1, Math.ceil(Math.sqrt(idx.length * fh / fw)));
	const rows = Math.ceil(idx.length / cols);
	const atlasW = cols * fw, atlasH = rows * fh;
	if (atlasW > 4096 || atlasH > 4096) console.warn(`  ! ${e.name} atlas ${atlasW}x${atlasH} exceeds 4096, raise step`);

	const atlas = new Uint8ClampedArray(atlasW * atlasH * 4);
	idx.forEach((fi, k) => {
		const cx = (k % cols) * fw, cy = Math.floor(k / cols) * fh;
		cropCopy(atlas, atlasW, all[fi], W, H, x0, y0, fw, fh, cx, cy);
	});

	const png = encodePNG(atlasW, atlasH, atlas);
	fs.writeFileSync(join(OUT_DIR, `${e.name}.png`), png);
	totalBytes += png.length;

	const [ox, oy] = meta.origin;
	const pivot = [
		Math.round(ox - x0 + (e.offset?.[0] ?? 0)),
		Math.round(oy - y0 + (e.offset?.[1] ?? 0)),
	];
	const json = {
		id: e.id, name: e.name, author: "patch-gg/pixelfx",
		w: fw, h: fh, cols, count: idx.length, pivot,
		fps: Math.round(r.fps / step), loop: false,
	};
	fs.writeFileSync(join(OUT_DIR, `${e.name}.json`), JSON.stringify(json));

	const pick = [0, Math.floor(idx.length * 0.12), Math.floor(idx.length * 0.28), Math.floor(idx.length * 0.45), Math.floor(idx.length * 0.66), idx.length - 1];
	const pv = previewStrip(atlas, atlasW, fw, fh, cols, pick.filter((v, i, a) => a.indexOf(v) === i));
	fs.writeFileSync(join(PREVIEW_DIR, `pixelfx_${e.name}.png`), encodePNG(pv.w, pv.h, pv.img));
	// 仅供本次预览用：把裁剪信息也打出来
	console.log(`${e.name.padEnd(9)} ${e.id.padEnd(28)} frames ${String(idx.length).padStart(3)}/${String(all.length).padStart(3)}  frame ${fw}x${fh}  atlas ${atlasW}x${atlasH}  pivot ${pivot.join(",")}  png ${(png.length / 1024).toFixed(0)}KB`);
}
console.log(`total png ${(totalBytes / 1024 / 1024).toFixed(2)} MB -> ${OUT_DIR}`);
