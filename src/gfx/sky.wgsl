// The hero's backdrop: a slate sky that deepens upwards, a horizon glow and
// soft aurora curtains tinted by whatever tasks are open, with the swarm's
// pheromone trails (trails.wgsl) glowing faintly over it. The canvas runs on
// below the hero so agents can leave it; below the hero's edge it's clear.

struct Sky {
  // horizon (0..1 of the hero), aspect, time, where the hero ends (uv y)
  frame: vec4f,
  // rgb of the open tasks, how much is going on (0..1)
  tint: vec4f,
  // x: 1 for the light theme (data-theme, lib/theme.ts), 0 for dark
  look: vec4f,
}

// Hero width, height (px), trail grid width, height (cells).
struct Trails {
  view: vec4f,
}

@group(0) @binding(0) var<uniform> sky: Sky;
@group(0) @binding(1) var<uniform> trails: Trails;
@group(0) @binding(2) var<storage, read> trail: array<vec4f>;

fn hash(p: vec2f) -> f32 {
  var p3 = fract(vec3f(p.xyx) * 0.1031);
  p3 += dot(p3, p3.yzx + 33.33);
  return fract((p3.x + p3.y) * p3.z);
}

fn noise(p: vec2f) -> f32 {
  let i = floor(p);
  let f = fract(p);
  let w = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(hash(i), hash(i + vec2f(1.0, 0.0)), w.x),
    mix(hash(i + vec2f(0.0, 1.0)), hash(i + vec2f(1.0, 1.0)), w.x),
    w.y
  );
}

fn fbm(p: vec2f) -> f32 {
  var sum = 0.0;
  var amp = 0.5;
  var q = p;
  for (var i = 0; i < 4; i++) {
    sum += noise(q) * amp;
    q = q * 2.03 + vec2f(1.7, 9.2);
    amp *= 0.5;
  }
  return sum;
}

// How the trails are shown: true lights up a fine dot grid (DOT_SPACING px
// apart); false draws them as smooth glowing paths.
const TRAIL_DOTS: bool = true;
const DOT_SPACING: f32 = 18.0;

fn trailAt(c: vec2i) -> vec3f {
  let size = vec2i(trails.view.zw);
  let q = clamp(c, vec2i(0), size - 1);
  return trail[u32(q.y * size.x + q.x)].rgb;
}

// The light theme: the same sky on paper. Colour is laid on like ink (mixed in)
// rather than added as light, which would wash out against the pale page.
fn paperSky(uv: vec2f, v: f32) -> vec3f {
  let horizon = sky.frame.x;
  let aspect = sky.frame.y;
  let t = sky.frame.z;
  let tint = sky.tint.rgb;
  let activity = sky.tint.a;

  // Mirrors --bg in globals.css: soft stone, not white.
  let page = vec3f(0.922, 0.914, 0.89);
  let above = horizon - v;

  // A cooler, slightly deeper stone at the horizon, settling back to the page.
  var col = mix(vec3f(0.875, 0.875, 0.885), page, smoothstep(-0.05, 0.6, above));

  // The horizon picks up the open tasks' colour, more than on the dark page needs.
  let band = exp(-abs(above) * 10.0);
  col = mix(col, tint, band * (0.08 + 0.16 * activity));

  let x = uv.x * aspect;
  let fold = fbm(vec2f(x * 0.8 + t * 0.012, t * 0.02));
  let curtain = smoothstep(0.42, 0.85, fbm(vec2f(x * 1.6 + fold * 2.2, above * 2.5 - t * 0.015)));
  let reach = smoothstep(0.0, 0.06, above) * (1.0 - smoothstep(0.08, 0.42, above));
  let auroraColor = mix(vec3f(0.35, 0.45, 0.95), tint, 0.55);
  col = mix(col, auroraColor, curtain * reach * (0.09 + 0.07 * activity));

  // Trails on the dot grid: faint graphite at rest, the trail's colour where the swarm has worked.
  let px = vec2f(uv.x, v) * trails.view.xy;
  let fadeOut = 1.0 - smoothstep(0.85, 1.0, v);
  let centre = (floor(px / DOT_SPACING) + 0.5) * DOT_SPACING;
  let lit = 1.0 - exp(-trailAt(vec2i(floor(centre / trails.view.xy * trails.view.zw))) * 3.0);
  let glow = max(lit.r, max(lit.g, lit.b));
  let aa = max(fwidth(px.x), 1e-3);
  let dot = (1.0 - smoothstep(-0.5 * aa, 0.5 * aa, length(px - centre) - (0.8 + 1.3 * glow))) * fadeOut;
  col = mix(col, vec3f(0.42, 0.44, 0.52), dot * 0.22);
  let ink = lit / max(glow, 1e-3) * 0.95;
  col = mix(col, ink, dot * min(1.0, glow * 1.6));

  return mix(col, page, smoothstep(0.7, 1.0, v));
}

@fragment
fn fs_main(@location(0) uv: vec2f) -> @location(0) vec4f {
  if (sky.look.x > 0.5) {
    let v = uv.y / sky.frame.w;
    var col = paperSky(uv, v);
    col += (hash(uv * vec2f(1733.0, 977.0) + sky.frame.z) - 0.5) / 255.0;
    return select(vec4f(col, 1.0), vec4f(0.0), uv.y > sky.frame.w);
  }

  // Measure everything within the hero, not the whole canvas.
  let v = uv.y / sky.frame.w;
  let horizon = sky.frame.x;
  let aspect = sky.frame.y;
  let t = sky.frame.z;
  let tint = sky.tint.rgb;
  let activity = sky.tint.a;

  let page = vec3f(0.039, 0.039, 0.043);
  // Distance above the horizon, in screen heights (negative below it).
  let above = horizon - v;

  // Sky: a lifted slate at the horizon, settling back to the page colour.
  var col = mix(vec3f(0.075, 0.082, 0.11), page, smoothstep(-0.05, 0.6, above));

  // Horizon glow, tinted by open tasks and breathing with how many there are.
  let band = exp(-abs(above) * 10.0);
  col += tint * band * (0.07 + 0.18 * activity);

  // Aurora curtains: folds that drift sideways, only in a band above the horizon.
  let x = uv.x * aspect;
  let fold = fbm(vec2f(x * 0.8 + t * 0.012, t * 0.02));
  let curtain = smoothstep(0.42, 0.85, fbm(vec2f(x * 1.6 + fold * 2.2, above * 2.5 - t * 0.015)));
  let reach = smoothstep(0.0, 0.06, above) * (1.0 - smoothstep(0.08, 0.42, above));
  let auroraColor = mix(vec3f(0.35, 0.45, 0.95), tint, 0.55);
  col += auroraColor * curtain * reach * (0.09 + 0.06 * activity);

  // A faint sheen on the floor, below the horizon.
  let below = max(-above, 0.0);
  col += tint * exp(-below * 5.0) * (0.03 + 0.05 * activity) * smoothstep(0.0, 0.05, below);

  // Pheromone trails, shown one of two ways (TRAIL_DOTS): lighting up a fine
  // dot grid, or as smooth glowing paths.
  let px = vec2f(uv.x, v) * trails.view.xy;
  let fadeOut = 1.0 - smoothstep(0.85, 1.0, v);
  if (TRAIL_DOTS) {
    // Each dot reads the trail at its centre: barely there at rest, brighter,
    // larger and in the trail's colour where the swarm has been working.
    let centre = (floor(px / DOT_SPACING) + 0.5) * DOT_SPACING;
    let lit = 1.0 - exp(-trailAt(vec2i(floor(centre / trails.view.xy * trails.view.zw))) * 3.0);
    let glow = max(lit.r, max(lit.g, lit.b));
    let aa = max(fwidth(px.x), 1e-3);
    let dot = 1.0 - smoothstep(-0.5 * aa, 0.5 * aa, length(px - centre) - (0.8 + 1.3 * glow));
    col += (vec3f(0.62, 0.66, 0.78) * 0.08 + lit * 1.5) * dot * fadeOut;
  } else {
    let g = px / trails.view.xy * trails.view.zw - 0.5;
    let c = vec2i(floor(g));
    let f = fract(g);
    let lit = mix(
      mix(trailAt(c), trailAt(c + vec2i(1, 0)), f.x),
      mix(trailAt(c + vec2i(0, 1)), trailAt(c + vec2i(1, 1)), f.x),
      f.y
    );
    col += (1.0 - exp(-lit * 1.4)) * 0.42 * fadeOut;
  }

  // Hand back to the page colour at the bottom edge.
  col = mix(col, page, smoothstep(0.7, 1.0, v));

  // Dither so the long, dark gradients don't band.
  col += (hash(uv * vec2f(1733.0, 977.0) + t) - 0.5) / 255.0;
  // Below the hero the canvas is clear.
  return select(vec4f(col, 1.0), vec4f(0.0), uv.y > sky.frame.w);
}
