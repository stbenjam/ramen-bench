#!/bin/bash
# Reference tsukemen scene: one standalone file, drawn entirely with canvas code.
set -euo pipefail
cat > /app/index.html <<'HTML'
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Vegan Tsukemen</title>
<style>
  html, body { margin: 0; height: 100%; background: #181310; }
  canvas { display: block; width: 100%; height: 100%; }
</style>
</head>
<body>
<canvas id="scene" aria-label="Vegan tsukemen noodles and steaming dipping broth"></canvas>
<script>
const canvas = document.getElementById("scene");
const ctx = canvas.getContext("2d");
const still = matchMedia("(prefers-reduced-motion: reduce)").matches;
let mx = 0, my = 0;

addEventListener("pointermove", (e) => {
  mx = (e.clientX / innerWidth - 0.5) * 2;
  my = (e.clientY / innerHeight - 0.5) * 2;
});

function draw(time) {
  const w = canvas.width = innerWidth * devicePixelRatio;
  const h = canvas.height = innerHeight * devicePixelRatio;
  const unit = Math.min(w, h);
  ctx.fillStyle = "#181310";
  ctx.fillRect(0, 0, w, h);

  // Noodle bowl (left)
  const nx = w * 0.37, ny = h * 0.56, nr = unit * 0.25;
  ctx.fillStyle = "#e6dfd3";
  ctx.beginPath();
  ctx.ellipse(nx, ny, nr * 1.06, nr * 0.42, 0, 0, Math.PI);
  ctx.fill();
  ctx.fillStyle = "#2b2420";
  ctx.beginPath();
  ctx.ellipse(nx, ny, nr, nr * 0.34, 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.strokeStyle = "#f2d68a";
  ctx.lineWidth = nr * 0.045;
  for (let i = 0; i < 10; i++) {
    ctx.beginPath();
    for (let x = -0.78; x <= 0.78; x += 0.05) {
      const y = Math.sin(x * 8 + i) * 0.045 + (i - 4.5) * 0.048;
      ctx.lineTo(nx + x * nr, ny + y * nr);
    }
    ctx.stroke();
  }
  ctx.fillStyle = "#2c4c34";
  ctx.fillRect(nx + nr * 0.3, ny - nr * 0.32, nr * 0.28, nr * 0.24);

  // Dipping broth bowl (right)
  const bx = w * 0.68, by = h * 0.54, br = unit * 0.18;
  ctx.fillStyle = "#3a2e28";
  ctx.beginPath();
  ctx.ellipse(bx, by, br * 1.08, br * 0.44, 0, 0, Math.PI);
  ctx.fill();
  ctx.fillStyle = "#a65d24";
  ctx.beginPath();
  ctx.ellipse(bx, by, br, br * 0.35, 0, 0, Math.PI * 2);
  ctx.fill();

  // Subtle broth shimmer and scallions
  ctx.strokeStyle = "rgba(255, 224, 178, 0.28)";
  ctx.lineWidth = br * 0.025;
  const pulse = still ? 0 : Math.sin(time / 900) * 0.06;
  ctx.beginPath();
  ctx.ellipse(bx + mx * br * 0.04, by + my * br * 0.02, br * (0.52 + pulse), br * (0.16 + pulse * 0.3), 0, 0, Math.PI * 2);
  ctx.stroke();

  [["#4f8c44", -0.35, -0.05], ["#4f8c44", 0.28, 0.08], ["#f0dfc0", 0.02, -0.1]].forEach(([color, x, y]) => {
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.ellipse(bx + x * br, by + y * br, br * 0.14, br * 0.07, x, 0, Math.PI * 2);
    ctx.fill();
  });

  // Rising steam from dipping broth
  ctx.strokeStyle = "rgba(255,255,255,0.18)";
  ctx.lineWidth = br * 0.05;
  ctx.lineCap = "round";
  for (let i = -1; i <= 1; i++) {
    ctx.beginPath();
    for (let t = 0; t < 1; t += 0.05) {
      const drift = still ? 0 : Math.sin(t * 6 + time / 700 + i) * br * 0.1 + mx * br * 0.12 * t;
      ctx.lineTo(bx + i * br * 0.32 + drift, by - br * 0.42 - t * br * 1.25);
    }
    ctx.stroke();
  }
  if (!still) requestAnimationFrame(draw);
}
requestAnimationFrame(draw);
addEventListener("resize", () => still && requestAnimationFrame(draw));
</script>
</body>
</html>
HTML
