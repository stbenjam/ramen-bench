#!/bin/bash
# Reference cup: one standalone file, drawn entirely with canvas code.
set -euo pipefail
cat > /app/index.html <<'HTML'
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Vegan Instant Ramen</title>
<style>
  html, body { margin: 0; height: 100%; overflow: hidden; background: #0d0806; }
  canvas { display: block; width: 100%; height: 100%; touch-action: none; }
</style>
</head>
<body>
<canvas id="cup" aria-label="A steaming cup of vegan instant ramen with a fork twirling noodles"></canvas>
<script>
const canvas = document.getElementById("cup");
const ctx = canvas.getContext("2d");
const reduce = matchMedia("(prefers-reduced-motion: reduce)");
const TAU = Math.PI * 2;
const STILL = 2600; // the moment drawn when motion is reduced
const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v));

// Seeded randomness keeps noodles, toppings and steam in place between frames.
let seed = 20261210;
const rand = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const noodles = Array.from({ length: 34 }, () => ({
  x: (rand() - 0.5) * 1.5, y: (rand() - 0.5) * 1.5, a: (rand() - 0.5) * 1.4,
  len: 0.5 + rand() * 0.8, ph: rand() * TAU,
}));
const toppings = [];
for (const [kind, n] of [["wakame", 4], ["tofu", 5], ["carrot", 6], ["corn", 11], ["scallion", 13], ["chili", 12]]) {
  for (let i = 0; i < n; i++) {
    const a = rand() * TAU, r = Math.sqrt(rand()) * 0.78;
    toppings.push({ kind, x: Math.cos(a) * r, y: Math.sin(a) * r, rot: rand() * TAU, s: 0.75 + rand() * 0.5, ph: rand() * TAU });
  }
}
toppings.sort((p, q) => p.y - q.y);
const oil = Array.from({ length: 16 }, () => ({ a: rand() * TAU, r: 0.15 + rand() * 0.7, v: 0.3 + rand() * 0.7, size: 0.5 + rand() }));
const puffs = Array.from({ length: 36 }, (_, i) => ({ x: rand() - 0.5, ph: rand(), v: 0.7 + rand() * 0.6, wob: rand() * TAU, size: 0.6 + rand() * 0.7, fork: i % 4 === 0 }));
const motes = Array.from({ length: 26 }, () => ({ x: rand(), y: rand(), r: rand(), v: 0.3 + rand(), ph: rand() * TAU }));

let W = 0, H = 0, dpr = 1, g;
function layout() {
  dpr = Math.min(devicePixelRatio || 1, 2);
  W = canvas.width = Math.max(1, Math.round(innerWidth * dpr));
  H = canvas.height = Math.max(1, Math.round(innerHeight * dpr));
  const u = Math.min(W * 0.5, H * 0.36), rx = u * 0.5, ry = rx * 0.33, top = H * 0.55, brx = u * 0.37;
  g = {
    u, cx: W / 2, top, rx, ry, bottom: top + u * 0.92, brx, bry: brx * 0.33,
    by: top + ry * 0.45, bwx: rx * 0.9, bwy: ry * 0.86, // broth surface
    hinge: top - ry * 0.536, // where the lid is still sealed to the rim
  };
}

const pointer = { x: 0, y: 0, seen: -Infinity, speed: 0 };
const state = { lift: 0.6, shift: 0.2, twirl: 1.2, last: 0 };

// The fork follows the pointer: higher lifts the noodles, sideways moves along the cup.
function aim(now) {
  if (now - pointer.seen > 4000) return [0.55 + 0.3 * Math.sin(now / 1900), 0.4 * Math.sin(now / 2900)];
  return [clamp((g.by - pointer.y * dpr) / (g.u * 0.85), 0.08, 1), clamp((pointer.x * dpr - g.cx) / g.rx, -1, 1)];
}

function radial(x, y, r, stops) {
  const grad = ctx.createRadialGradient(x, y, 0, x, y, r);
  for (const [at, color] of stops) grad.addColorStop(at, color);
  return grad;
}
function linear(x0, y0, x1, y1, stops) {
  const grad = ctx.createLinearGradient(x0, y0, x1, y1);
  for (const [at, color] of stops) grad.addColorStop(at, color);
  return grad;
}
function trace(points) {
  ctx.beginPath();
  points.forEach(([x, y], i) => (i ? ctx.lineTo(x, y) : ctx.moveTo(x, y)));
}
function noodleStroke(w) {
  ctx.lineCap = "round"; ctx.lineJoin = "round";
  ctx.strokeStyle = "rgba(110,58,16,0.6)"; ctx.lineWidth = w * 1.7; ctx.stroke();
  ctx.strokeStyle = "#eccb7a"; ctx.lineWidth = w; ctx.stroke();
  ctx.strokeStyle = "rgba(255,247,215,0.6)"; ctx.lineWidth = w * 0.35; ctx.stroke();
}

function backdrop(t) {
  const { cx, top, u } = g;
  ctx.fillStyle = linear(0, 0, 0, H, [[0, "#0a0605"], [1, "#150c09"]]);
  ctx.fillRect(0, 0, W, H);
  const flick = 0.92 + 0.08 * Math.sin(t / 830) * Math.sin(t / 1290);
  ctx.fillStyle = radial(cx, top - u * 0.25, u * 2.4, [[0, `rgba(255,150,70,${0.3 * flick})`], [0.35, `rgba(170,70,30,${0.12 * flick})`], [1, "rgba(0,0,0,0)"]]);
  ctx.fillRect(0, 0, W, H);
  for (const m of motes) {
    const x = ((m.x + t * 0.000005 * m.v) % 1) * W;
    const y = H * (0.05 + m.y * 0.5) + Math.sin(t * 0.0004 + m.ph) * H * 0.015;
    const r = u * (0.006 + m.r * 0.028);
    const a = (0.04 + 0.08 * m.r) * (0.6 + 0.4 * Math.sin(t * 0.0009 + m.ph));
    ctx.fillStyle = radial(x, y, r, [[0, `rgba(255,190,120,${a})`], [1, "rgba(255,190,120,0)"]]);
    ctx.fillRect(x - r, y - r, r * 2, r * 2);
  }
  const tableY = top + u * 0.34;
  ctx.fillStyle = linear(0, tableY - u * 0.04, 0, H, [[0, "rgba(58,36,24,0)"], [0.06, "#3a2418"], [0.3, "#22150e"], [1, "#0b0605"]]);
  ctx.fillRect(0, tableY - u * 0.04, W, H);
  ctx.lineWidth = Math.max(1, u * 0.003);
  for (let i = 1; i < 10; i++) {
    const y = tableY + (H - tableY) * (i / 10) ** 1.5;
    ctx.strokeStyle = `rgba(255,200,150,${0.035 - i * 0.002})`;
    ctx.beginPath();
    for (let x = 0; x <= W; x += W / 40) ctx.lineTo(x, y + Math.sin(x / u * 2 + i * 1.7) * u * 0.01);
    ctx.stroke();
  }
  ctx.save();
  ctx.translate(cx, g.bottom); ctx.scale(1, 0.26);
  ctx.fillStyle = radial(0, 0, u * 1.7, [[0, `rgba(255,140,60,${0.22 * flick})`], [1, "rgba(255,140,60,0)"]]);
  ctx.fillRect(-u * 1.7, -u * 1.7, u * 3.4, u * 3.4);
  ctx.restore();
  ctx.save();
  ctx.translate(cx + u * 0.05, g.bottom + g.bry * 0.6); ctx.scale(1, 0.32);
  ctx.fillStyle = radial(0, 0, g.brx * 1.6, [[0, "rgba(0,0,0,0.75)"], [0.6, "rgba(0,0,0,0.35)"], [1, "rgba(0,0,0,0)"]]);
  ctx.fillRect(-g.brx * 1.6, -g.brx * 1.6, g.brx * 3.2, g.brx * 3.2);
  ctx.restore();
}

// Height f runs from the rim (0) to the base (1) of the tapered cup.
function ring(f) {
  return [g.top + (g.bottom - g.top) * f, g.rx + (g.brx - g.rx) * f, g.ry + (g.bry - g.ry) * f];
}
function band(f0, f1) {
  const [y0, a0, b0] = ring(f0), [y1, a1, b1] = ring(f1);
  ctx.beginPath();
  ctx.ellipse(g.cx, y0, a0, b0, 0, Math.PI, 0, true);
  ctx.ellipse(g.cx, y1, a1, b1, 0, 0, Math.PI, false);
  ctx.closePath();
}
function wave(f, color, width, n, ph) {
  const [y, a, b] = ring(f), points = [];
  for (let i = 0; i <= 90; i++) {
    const th = -Math.PI / 2 + Math.PI * i / 90;
    points.push([g.cx + Math.sin(th) * a, y + Math.cos(th) * b + Math.sin(th * n + ph) * g.u * 0.014]);
  }
  trace(points);
  ctx.strokeStyle = color; ctx.lineWidth = width; ctx.lineCap = "round"; ctx.stroke();
}

function cup() {
  const { cx, top, rx, ry, u } = g;
  ctx.beginPath(); ctx.ellipse(cx, top, rx, ry, 0, 0, TAU);
  ctx.fillStyle = "#e7dac3"; ctx.fill();
  band(0, 1); ctx.fillStyle = "#f2e9da"; ctx.fill();
  band(0.36, 0.7); ctx.fillStyle = "#b5261d"; ctx.fill();
  band(0.325, 0.345); ctx.fillStyle = "#d9a441"; ctx.fill();
  band(0.715, 0.735); ctx.fill();
  band(0.9, 0.925); ctx.fillStyle = "#b5261d"; ctx.fill();
  wave(0.17, "#c3372a", u * 0.013, 11, 0);
  wave(0.235, "#d9a441", u * 0.006, 11, 1.2);
  // A leaf on a cream disc marks the cup as vegan.
  const [y0] = ring(0.36), [y1] = ring(0.7), [ym, , bm] = ring(0.53);
  const er = (y1 - y0) * 0.36, ey = ym + bm;
  ctx.beginPath(); ctx.arc(cx, ey, er, 0, TAU);
  ctx.fillStyle = "#f4ecdc"; ctx.fill();
  ctx.lineWidth = u * 0.006; ctx.strokeStyle = "#d9a441"; ctx.stroke();
  ctx.save(); ctx.translate(cx, ey); ctx.rotate(-0.65);
  ctx.beginPath(); ctx.moveTo(-er * 0.62, 0);
  ctx.quadraticCurveTo(0, -er * 0.78, er * 0.62, 0); ctx.quadraticCurveTo(0, er * 0.78, -er * 0.62, 0);
  ctx.fillStyle = "#4c9a39"; ctx.fill();
  ctx.beginPath(); ctx.moveTo(-er * 0.78, 0); ctx.lineTo(er * 0.5, 0);
  ctx.strokeStyle = "#a8d98a"; ctx.lineWidth = u * 0.005; ctx.stroke();
  ctx.restore();
  // Cylindrical shading over the whole printed body.
  band(0, 1);
  ctx.fillStyle = linear(cx - rx, 0, cx + rx, 0, [[0, "rgba(20,8,4,0.66)"], [0.14, "rgba(20,8,4,0.26)"], [0.32, "rgba(255,240,220,0.16)"], [0.42, "rgba(255,240,220,0.04)"], [0.62, "rgba(20,8,4,0.1)"], [0.86, "rgba(20,8,4,0.42)"], [1, "rgba(20,8,4,0.72)"]]);
  ctx.fill();
  ctx.fillStyle = linear(0, top, 0, g.bottom + g.bry, [[0, "rgba(0,0,0,0)"], [0.7, "rgba(0,0,0,0.08)"], [1, "rgba(0,0,0,0.35)"]]);
  ctx.fill();
  ctx.strokeStyle = "rgba(255,150,80,0.35)"; ctx.lineWidth = u * 0.006;
  for (const side of [-1, 1]) {
    ctx.beginPath(); ctx.moveTo(cx + side * rx, top); ctx.lineTo(cx + side * g.brx, g.bottom); ctx.stroke();
  }
}

function topping(p, t) {
  const s = p.s * g.u;
  ctx.save();
  ctx.translate(g.cx + p.x * g.bwx, g.by + p.y * g.bwy + Math.sin(t * 0.0011 + p.ph) * g.u * 0.004);
  if (p.kind === "tofu") {
    const h = s * 0.024, dz = s * 0.016, c = Math.cos(p.rot), sn = Math.sin(p.rot);
    const corners = [[-h, -h], [h, -h], [h, h], [-h, h]].map(([a, b]) => [a * c - b * sn, (a * sn + b * c) * 0.45]);
    corners.forEach(([a, b], i) => {
      const [e, f] = corners[(i + 1) % 4];
      trace([[a, b], [e, f], [e, f + dz], [a, b + dz]]);
      ctx.fillStyle = i % 2 ? "#a36f35" : "#bd8a4a"; ctx.fill();
    });
    trace(corners); ctx.closePath(); ctx.fillStyle = "#f1dba9"; ctx.fill();
  } else {
    ctx.scale(1, 0.55); ctx.rotate(p.rot);
    ctx.beginPath();
    if (p.kind === "wakame") {
      for (let k = 0; k <= 24; k++) {
        const a = k / 24 * TAU, r = s * 0.042 * (1 + 0.22 * Math.sin(k * 3 + p.ph));
        ctx.lineTo(Math.cos(a) * r * 1.3, Math.sin(a) * r * 0.7);
      }
      ctx.fillStyle = "#24432a"; ctx.fill();
      ctx.strokeStyle = "#3f6e3c"; ctx.lineWidth = s * 0.004; ctx.stroke();
    } else if (p.kind === "carrot") {
      ctx.ellipse(0, 0, s * 0.022, s * 0.012, 0, 0, TAU); ctx.fillStyle = "#e8742a"; ctx.fill();
    } else if (p.kind === "corn") {
      ctx.ellipse(0, 0, s * 0.014, s * 0.011, 0, 0, TAU); ctx.fillStyle = "#f6c945"; ctx.fill();
      ctx.beginPath(); ctx.arc(-s * 0.004, -s * 0.004, s * 0.004, 0, TAU); ctx.fillStyle = "rgba(255,250,220,0.8)"; ctx.fill();
    } else if (p.kind === "scallion") {
      ctx.arc(0, 0, s * 0.017, 0, TAU);
      ctx.fillStyle = "rgba(205,236,160,0.8)"; ctx.fill();
      ctx.strokeStyle = "#4f9f33"; ctx.lineWidth = s * 0.0065; ctx.stroke();
    } else {
      ctx.arc(0, 0, s * 0.0045, 0, TAU); ctx.fillStyle = "#c62f1a"; ctx.fill();
    }
  }
  ctx.restore();
}

function opening(t) {
  const { cx, top, rx, ry, u } = g;
  ctx.save();
  ctx.beginPath(); ctx.ellipse(cx, top, rx * 0.965, ry * 0.93, 0, 0, TAU); ctx.clip();
  ctx.beginPath(); ctx.rect(0, g.hinge, W, H); ctx.clip();
  ctx.fillStyle = linear(0, g.hinge, 0, top + ry, [[0, "#6d5a47"], [1, "#2a1c14"]]);
  ctx.fillRect(cx - rx, g.hinge, rx * 2, top + ry - g.hinge);
  ctx.beginPath(); ctx.ellipse(cx, g.by, g.bwx, g.bwy, 0, 0, TAU); ctx.clip();
  ctx.fillStyle = radial(cx - g.bwx * 0.25, g.by - g.bwy * 0.3, g.bwx * 1.15, [[0, "#e9b15a"], [0.45, "#c27a33"], [1, "#6a3414"]]);
  ctx.fillRect(cx - rx, g.hinge, rx * 2, top + ry - g.hinge);
  for (const n of noodles) {
    const ox = cx + n.x * g.bwx, oy = g.by + n.y * g.bwy;
    const dx = Math.cos(n.a), dy = Math.sin(n.a) * 0.35, dl = Math.hypot(dx, dy);
    const len = n.len * g.bwx * 0.55, points = [];
    for (let i = 0; i <= 36; i++) {
      const s = i / 36 - 0.5, wob = Math.sin(i * 1.15 + n.ph + t * 0.0006) * u * 0.009;
      points.push([ox + dx / dl * s * len * 2 - dy / dl * wob, oy + dy / dl * s * len * 2 + dx / dl * wob]);
    }
    trace(points); noodleStroke(u * 0.012);
  }
  for (const o of oil) {
    const a = o.a + t * 0.00005 * o.v;
    ctx.beginPath();
    ctx.ellipse(cx + Math.cos(a) * o.r * g.bwx, g.by + Math.sin(a) * o.r * g.bwy, u * 0.011 * o.size, u * 0.0065 * o.size, 0, 0, TAU);
    ctx.fillStyle = "rgba(255,160,50,0.35)"; ctx.fill();
    ctx.strokeStyle = "rgba(255,225,160,0.45)"; ctx.lineWidth = u * 0.002; ctx.stroke();
  }
  for (const p of toppings) topping(p, t);
  ctx.globalCompositeOperation = "screen";
  const sx = cx - g.bwx * 0.3 + Math.sin(t * 0.0003) * g.bwx * 0.08;
  ctx.fillStyle = radial(sx, g.by - g.bwy * 0.4, g.bwx * 0.45, [[0, "rgba(255,236,200,0.22)"], [1, "rgba(255,236,200,0)"]]);
  ctx.fillRect(cx - rx, g.hinge, rx * 2, top + ry - g.hinge);
  ctx.globalCompositeOperation = "source-over";
  ctx.beginPath(); ctx.ellipse(cx, g.by, g.bwx, g.bwy, 0, 0, TAU);
  ctx.strokeStyle = "rgba(40,16,6,0.35)"; ctx.lineWidth = u * 0.05; ctx.stroke();
  ctx.restore();
  ctx.beginPath(); ctx.ellipse(cx, top, rx, ry, 0, 0, TAU);
  ctx.lineWidth = u * 0.03; ctx.strokeStyle = "#f4ecdf"; ctx.stroke();
  ctx.strokeStyle = linear(cx - rx, 0, cx + rx, 0, [[0, "rgba(20,8,4,0.55)"], [0.3, "rgba(20,8,4,0)"], [0.7, "rgba(20,8,4,0)"], [1, "rgba(20,8,4,0.6)"]]);
  ctx.stroke();
  ctx.beginPath(); ctx.ellipse(cx, top + u * 0.006, rx, ry, 0, 0.25, Math.PI - 0.25);
  ctx.strokeStyle = "rgba(255,255,255,0.7)"; ctx.lineWidth = u * 0.006; ctx.stroke();
}

// The peeled lid stands up from the seal: its foil underside faces us and the
// printed top curls back at the edge.
function lid(t) {
  const { cx, rx: R, u } = g, c = 0.536 * R, peak = R + c, fold = peak * 0.8;
  const k = 0.58 + 0.015 * Math.sin(t / 1900);
  const shear = 0.12 + 0.04 * Math.sin(t / 2300) + 0.04 * state.shift;
  const half = s => Math.sqrt(Math.max(0, R * R - (s - c) * (s - c)));
  const rise = s => (s <= fold ? s * k : fold * k + (s - fold) * k * 0.55);
  const pt = (x, s) => [cx + x + shear * s, g.hinge - rise(s)];
  const side = (from, to, sign) => Array.from({ length: 25 }, (_, i) => {
    const s = from + (to - from) * i / 24;
    return pt(sign * half(s), s);
  });
  const [fl, fm, fr] = [pt(-half(fold), fold), pt(0, fold), pt(half(fold), fold)];
  const foldCurve = () => ctx.quadraticCurveTo(fm[0], fm[1] - u * 0.03, fr[0], fr[1]);
  trace(side(0, fold, -1)); foldCurve();
  for (const [x, y] of side(fold, 0, 1)) ctx.lineTo(x, y);
  ctx.closePath();
  ctx.save();
  ctx.fillStyle = linear(cx - R, 0, cx + R, 0, [[0, "#80878e"], [0.25, "#dfe3e6"], [0.45, "#f7f8f9"], [0.7, "#b9c0c6"], [1, "#6f777e"]]);
  ctx.fill();
  ctx.strokeStyle = "rgba(255,214,170,0.45)"; ctx.lineWidth = u * 0.004; ctx.stroke();
  ctx.clip();
  const topY = fm[1];
  ctx.fillStyle = radial(cx - R * 0.4, topY + R * 0.3, R * 1.1, [[0, "rgba(255,170,90,0.22)"], [1, "rgba(255,170,90,0)"]]);
  ctx.fillRect(cx - R * 1.5, topY - u * 0.1, R * 3, g.hinge - topY + u * 0.2);
  ctx.fillStyle = linear(0, g.hinge, 0, g.hinge - R * 0.35, [[0, "rgba(30,20,14,0.45)"], [1, "rgba(30,20,14,0)"]]);
  ctx.fillRect(cx - R * 1.5, g.hinge - R * 0.35, R * 3, R * 0.35);
  ctx.lineWidth = u * 0.004;
  for (let i = -4; i <= 4; i++) {
    ctx.strokeStyle = i % 2 ? "rgba(255,255,255,0.14)" : "rgba(60,66,72,0.1)";
    ctx.beginPath(); ctx.moveTo(cx + i * R * 0.24, g.hinge); ctx.lineTo(cx + i * R * 0.24 + R * 0.35, topY); ctx.stroke();
  }
  ctx.restore();
  ctx.beginPath(); ctx.moveTo(fl[0], fl[1]); foldCurve();
  for (const [x, y] of side(fold, peak, 1)) ctx.lineTo(x, y);
  for (const [x, y] of side(peak, fold, -1)) ctx.lineTo(x, y);
  ctx.closePath();
  ctx.fillStyle = linear(0, fm[1], 0, pt(0, peak)[1], [[0, "#7d1812"], [0.45, "#c8352a"], [1, "#e9d7b8"]]);
  ctx.fill();
  ctx.beginPath(); ctx.moveTo(fl[0], fl[1]); foldCurve();
  ctx.strokeStyle = "rgba(255,248,235,0.85)"; ctx.lineWidth = u * 0.006; ctx.stroke();
}

function helix(r, y0, y1, ph, front) {
  const turns = 3.2 * TAU, steps = 160, ry = r * 0.32;
  ctx.beginPath();
  let pen = false;
  for (let i = 0; i <= steps; i++) {
    const s = i / steps * turns, q = s + ph + state.twirl;
    if (Math.cos(q) > 0 !== front) { pen = false; continue; }
    const rr = r * (1 + 0.08 * Math.sin(s * 7));
    const x = Math.sin(q) * rr, y = y0 + (y1 - y0) * s / turns + Math.cos(q) * ry;
    pen ? ctx.lineTo(x, y) : ctx.moveTo(x, y);
    pen = true;
  }
}

function fork(t) {
  const u = g.u * 1.2;
  const fx = g.cx + state.shift * g.rx * 0.42;
  const fy = g.by - (0.16 + state.lift * 0.72) * g.u;
  const a = 0.36 + state.shift * 0.08 + Math.sin(t / 1500) * 0.02;
  const ca = Math.cos(a), sa = Math.sin(a);
  const world = (x, y) => [fx + x * ca - y * sa, fy + x * sa + y * ca];
  // Strands hang from the twirled bundle back down into the broth.
  for (let j = 0; j < 6; j++) {
    const [sx, sy] = world((j / 5 - 0.5) * 0.12 * u, -0.03 * u);
    const ex = fx + (j / 5 - 0.5) * 0.26 * g.u + Math.sin(j * 2.3) * 0.03 * g.u;
    const ey = g.by + g.bwy * (0.05 + 0.1 * Math.sin(j * 1.7));
    const sway = Math.sin(t * 0.0021 + j) * g.u * 0.03 * (0.3 + state.lift);
    const points = [];
    for (let i = 0; i <= 30; i++) {
      const p = i / 30, q = 1 - p;
      const x = q * q * q * sx + 3 * q * q * p * (sx + sway) + 3 * q * p * p * (ex - sway) + p * p * p * ex;
      const y = q * q * q * sy + 3 * q * q * p * (sy + (ey - sy) * 0.35) + 3 * q * p * p * (ey - (ey - sy) * 0.4) + p * p * p * ey;
      points.push([x + Math.sin(i * 1.3 + j * 2 + state.twirl * 3) * g.u * 0.007, y]);
    }
    trace(points); noodleStroke(g.u * 0.012);
  }
  ctx.save();
  ctx.translate(fx, fy); ctx.rotate(a);
  ctx.beginPath(); ctx.ellipse(0, -0.085 * u, 0.07 * u, 0.068 * u, 0, 0, TAU);
  ctx.fillStyle = radial(-0.02 * u, -0.1 * u, 0.08 * u, [[0, "#e7c472"], [1, "#a87a32"]]); ctx.fill();
  const coils = [[0.078, 0], [0.066, 2.1], [0.084, 4.2]];
  for (const [r, ph] of coils) { helix(r * u, -0.02 * u, -0.15 * u, ph, false); noodleStroke(u * 0.011); }
  ctx.fillStyle = linear(-0.06 * u, 0, 0.06 * u, 0, [[0, "#5c636b"], [0.35, "#dfe4e9"], [0.55, "#f7f9fb"], [1, "#6a727a"]]);
  for (let i = 0; i < 4; i++) {
    const x = (i - 1.5) * 0.03 * u, w = 0.017 * u;
    ctx.beginPath(); ctx.moveTo(x - w / 2, -0.17 * u); ctx.lineTo(x - w / 2, -w / 2);
    ctx.arc(x, -w / 2, w / 2, Math.PI, 0, true); ctx.lineTo(x + w / 2, -0.17 * u); ctx.fill();
  }
  ctx.beginPath();
  ctx.moveTo(-0.062 * u, -0.16 * u);
  ctx.quadraticCurveTo(-0.064 * u, -0.25 * u, -0.02 * u, -0.3 * u);
  ctx.lineTo(-0.018 * u, -0.62 * u);
  ctx.quadraticCurveTo(-0.034 * u, -0.9 * u, -0.03 * u, -1.05 * u);
  ctx.arc(0, -1.05 * u, 0.03 * u, Math.PI, 0);
  ctx.quadraticCurveTo(0.034 * u, -0.9 * u, 0.018 * u, -0.62 * u);
  ctx.lineTo(0.02 * u, -0.3 * u);
  ctx.quadraticCurveTo(0.064 * u, -0.25 * u, 0.062 * u, -0.16 * u);
  ctx.closePath(); ctx.fill();
  ctx.strokeStyle = "rgba(30,34,38,0.5)"; ctx.lineWidth = u * 0.003; ctx.stroke();
  ctx.beginPath(); ctx.moveTo(-0.006 * u, -0.33 * u); ctx.lineTo(-0.01 * u, -0.98 * u);
  ctx.strokeStyle = "rgba(255,255,255,0.7)"; ctx.lineWidth = u * 0.006; ctx.lineCap = "round"; ctx.stroke();
  for (const [r, ph] of coils) { helix(r * u, -0.02 * u, -0.15 * u, ph, true); noodleStroke(u * 0.011); }
  ctx.restore();
  return world;
}

// Broth drips from the lifted noodles and rings out on the surface.
function drips(t, world) {
  const { u } = g;
  for (let i = 0; i < 2; i++) {
    const p = (t / 2300 + i * 0.5) % 1;
    const [sx, sy] = world((i ? 0.02 : -0.025) * u, 0.004 * u);
    const ey = g.by + g.bwy * 0.15;
    if (sy >= ey) continue;
    if (p < 0.5) {
      const y = sy + (ey - sy) * (p / 0.5) ** 2;
      ctx.beginPath(); ctx.ellipse(sx, y, u * 0.006, u * 0.009, 0, 0, TAU);
      ctx.fillStyle = "rgba(236,172,84,0.9)"; ctx.fill();
    } else {
      const q = (p - 0.5) / 0.5;
      ctx.beginPath(); ctx.ellipse(sx, ey, q * u * 0.08, q * u * 0.024, 0, 0, TAU);
      ctx.strokeStyle = `rgba(255,228,180,${0.5 * (1 - q)})`; ctx.lineWidth = u * 0.004; ctx.stroke();
    }
  }
}

function steam(t, world) {
  const { u } = g, [fx, fy] = world(0, -0.09 * u);
  const lean = 0.15 * Math.sin(t / 3700) - state.shift * 0.25;
  ctx.save();
  ctx.globalCompositeOperation = "screen";
  for (const p of puffs) {
    const life = (t * 0.00009 * p.v + p.ph) % 1;
    const x = (p.fork ? fx : g.cx + p.x * g.rx * 1.6) + Math.sin(t * 0.0006 * p.v + p.wob + life * 5) * u * 0.07 * life + lean * u * life * life;
    const y = (p.fork ? fy : g.by) - life * u * (p.fork ? 0.8 : 1.5);
    const r = u * (0.05 + life * 0.2) * p.size;
    const alpha = Math.sin(Math.PI * life) ** 1.6 * (p.fork ? 0.14 : 0.2);
    ctx.fillStyle = radial(x, y, r, [[0, `rgba(255,236,214,${alpha})`], [1, "rgba(255,236,214,0)"]]);
    ctx.fillRect(x - r, y - r, r * 2, r * 2);
  }
  ctx.lineCap = "round"; ctx.lineWidth = u * 0.018;
  ctx.strokeStyle = linear(0, g.by - u * 0.1, 0, g.by - u * 1.3, [[0, "rgba(255,236,214,0)"], [0.4, "rgba(255,236,214,0.1)"], [1, "rgba(255,236,214,0)"]]);
  for (let w = -1; w <= 1; w++) {
    trace(Array.from({ length: 25 }, (_, i) => {
      const p = i / 24;
      return [g.cx + w * g.rx * 0.45 + Math.sin(p * 5 + t / 900 + w * 2) * u * 0.07 * p + lean * u * p * p, g.by - u * 0.1 - p * u * 1.2];
    }));
    ctx.stroke();
  }
  ctx.restore();
}

function render(t) {
  backdrop(t);
  cup();
  opening(t);
  lid(t);
  const world = fork(t);
  if (!reduce.matches) drips(t, world);
  steam(t, world);
  ctx.fillStyle = radial(g.cx, H * 0.5, Math.max(W, H) * 0.8, [[0.4, "rgba(0,0,0,0)"], [1, "rgba(0,0,0,0.6)"]]);
  ctx.fillRect(0, 0, W, H);
}

let frame = 0;
function tick(now) {
  frame = 0;
  if (reduce.matches) {
    [state.lift, state.shift] = aim(STILL);
    state.last = 0;
    render(STILL);
    return;
  }
  const dt = state.last ? Math.min(64, now - state.last) : 16;
  state.last = now;
  const [lift, shift] = aim(now), ease = 1 - Math.exp(-dt / 260);
  state.lift += (lift - state.lift) * ease;
  state.shift += (shift - state.shift) * ease;
  pointer.speed *= Math.exp(-dt / 400);
  state.twirl += dt * (0.0012 + Math.min(pointer.speed, 4) * 0.0015);
  render(now);
  frame = requestAnimationFrame(tick);
}
const wake = () => { if (!frame) frame = requestAnimationFrame(tick); };

addEventListener("pointermove", e => {
  if (performance.now() - pointer.seen < 200) pointer.speed += Math.hypot(e.clientX - pointer.x, e.clientY - pointer.y) * dpr / g.u * 3;
  pointer.x = e.clientX; pointer.y = e.clientY; pointer.seen = performance.now();
  wake();
});
document.documentElement.addEventListener("pointerleave", () => { pointer.seen = -Infinity; wake(); });
addEventListener("resize", () => { layout(); wake(); });
reduce.addEventListener("change", wake);
layout();
wake();
</script>
</body>
</html>
HTML
