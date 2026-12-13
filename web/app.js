// OmakaseBSD: one shared clock drives the mixer, the lanes and the fugu.
(() => {
  const BPM = 96;
  const STEP_MS = 60000 / BPM / 4; // sixteenth notes
  const reduce = matchMedia("(prefers-reduced-motion: reduce)");
  const root = document.documentElement;

  // Draw the step lanes from their patterns.
  const lanes = [...document.querySelectorAll("[data-pattern]")].map((el) => {
    const box = el.querySelector(".steps");
    const cells = [...el.dataset.pattern].map((ch) => {
      const i = document.createElement("i");
      if (ch === "x") i.className = "x";
      else if (ch === "o") i.className = "o";
      box.appendChild(i);
      return i;
    });
    return { el, cells, playing: el.classList.contains("play") };
  });

  // Mixer channels behave as tabs.
  const chans = [...document.querySelectorAll(".ch")];
  const title = document.getElementById("ch-title");
  const status = document.getElementById("ch-status");
  const text = document.getElementById("ch-text");
  const select = (ch, focus) => {
    chans.forEach((c) => {
      const on = c === ch;
      c.setAttribute("aria-selected", on);
      c.tabIndex = on ? 0 : -1;
    });
    title.textContent = ch.dataset.title;
    status.textContent = ch.dataset.status;
    text.textContent = ch.dataset.text;
    if (focus) ch.focus();
  };
  chans.forEach((c, i) => {
    c.tabIndex = i === 0 ? 0 : -1;
    c.addEventListener("click", () => select(c));
    c.addEventListener("keydown", (e) => {
      const d = { ArrowDown: 1, ArrowRight: 1, ArrowUp: -1, ArrowLeft: -1 }[e.key];
      if (e.key === "Home") { e.preventDefault(); select(chans[0], true); }
      else if (e.key === "End") { e.preventDefault(); select(chans[chans.length - 1], true); }
      else if (d) { e.preventDefault(); select(chans[(i + d + chans.length) % chans.length], true); }
    });
  });

  // Clock.
  const barEl = document.getElementById("bar");
  const beatEl = document.getElementById("beat");
  const fugu = document.querySelector(".fugu-art");
  let step = 0, bar = 1, timer = null, next = 0;

  const tick = () => {
    const s = step % 16;
    const prev = (s + 15) % 16;
    for (const l of lanes) {
      if (!l.playing) continue;
      l.cells[prev].classList.remove("now");
      l.cells[s].classList.add("now");
    }
    if (s % 4 === 0) {
      beatEl.textContent = s / 4 + 1;
      root.classList.toggle("on-beat", true);
      setTimeout(() => root.classList.remove("on-beat"), STEP_MS);
      audio.beat(s === 0);
    }
    if (s === 0) {
      barEl.textContent = String(bar).padStart(4, "0");
      bar++;
    }
    if (fugu) fugu.classList.toggle("puff", s < 4);
    step++;
  };

  const loop = () => {
    tick();
    next += STEP_MS;
    timer = setTimeout(loop, Math.max(0, next - performance.now()));
  };
  const start = () => {
    if (timer || reduce.matches || document.hidden) return;
    next = performance.now();
    loop();
  };
  const stop = () => {
    clearTimeout(timer);
    timer = null;
    lanes.forEach((l) => l.cells.forEach((c) => c.classList.remove("now")));
    if (fugu) fugu.classList.remove("puff");
  };
  document.addEventListener("visibilitychange", () => (document.hidden ? stop() : start()));
  reduce.addEventListener("change", () => (reduce.matches ? stop() : start()));

  // Optional click track. Off until asked for.
  const audio = {
    ctx: null, on: false,
    beat(accent) {
      if (!this.on || !this.ctx) return;
      const t = this.ctx.currentTime;
      const o = this.ctx.createOscillator();
      const g = this.ctx.createGain();
      o.type = "sine";
      o.frequency.setValueAtTime(accent ? 150 : 1800, t);
      if (accent) o.frequency.exponentialRampToValueAtTime(45, t + 0.18);
      g.gain.setValueAtTime(accent ? 0.5 : 0.06, t);
      g.gain.exponentialRampToValueAtTime(0.001, t + (accent ? 0.22 : 0.04));
      o.connect(g).connect(this.ctx.destination);
      o.start(t);
      o.stop(t + 0.25);
    },
  };
  const btn = document.getElementById("sound");
  const label = document.getElementById("sound-label");
  btn.addEventListener("click", () => {
    audio.on = !audio.on;
    if (audio.on && !audio.ctx) audio.ctx = new AudioContext();
    if (audio.ctx) audio.on ? audio.ctx.resume() : audio.ctx.suspend();
    btn.setAttribute("aria-pressed", audio.on);
    label.textContent = audio.on ? "sound on" : "sound off";
    start();
  });

  start();
})();
