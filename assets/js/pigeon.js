// Hidden minigame: a pixel pigeon starts on the header, flies down to the footer when you scroll,
// and clicking it opens Pigeon vs Seagulls. Everything is pixel art drawn from the strings below.
(() => {
  const footer = document.querySelector(".site-footer");
  if (!footer) return;
  const PL = document.documentElement.lang.startsWith("pl");
  const T = PL
    ? { hint: "Sekretna gra: Gołąb kontra mewy", title: "Gołąb kontra mewy", how: "Ruch: mysz lub strzałki · Strzał: przytrzymaj klik lub spację · Nie wpadnij do wody!", howTouch: "Przesuwaj palcem, żeby latać i strzelać. Nie wpadnij do wody!", start: "Kliknij, żeby zacząć", over: "Koniec gry", again: "Kliknij, żeby zagrać jeszcze raz", score: "Wynik", best: "Rekord", close: "Zamknij grę", mute: "Dźwięk" }
    : { hint: "Secret game: Pigeon vs Seagulls", title: "Pigeon vs Seagulls", how: "Move: mouse or arrows · Shoot: hold click or Space · Stay out of the water!", howTouch: "Drag your finger to fly and shoot. Stay out of the water!", start: "Click to start", over: "Game over", again: "Click to play again", score: "Score", best: "Best", close: "Close game", mute: "Sound" };

  // ---------- pixel art: every sprite gets the same 1px outline, added in code ----------
  const OUT = "#1b1f27";
  const PAL = {
    g: "#9aa3b0", l: "#c9d0da", d: "#6b7380", n: "#4fae8c", p: "#8a6bbd", o: "#f59b42", b: "#5a5e68", f: "#e2706b", // pigeon
    w: "#f6f8fa", s: "#a9b4c2", x: "#3a3f4a", y: "#f5c242", r: "#e5352b", // seagull
    c: "#d8e7f3", u: "#ffd75e", h: "#fff2b0", m: "#ff5a5a", q: "#ffb3b3", e: "#7d8594", C: "#b9742f", D: "#f3d59a", // clouds, sun, hearts, bread
    a: "#f5b85c", A: "#ffd98f", S: "#b97b2a", i: OUT, // buttons
  };
  const N4 = [[1, 0], [-1, 0], [0, 1], [0, -1]];
  function sprite(rows, { w, h, pal = PAL, skip = "f", outline = true } = {}) {
    w ||= Math.max(...rows.map((r) => r.length));
    h ||= rows.length;
    const cv = document.createElement("canvas");
    cv.width = w + 2; cv.height = h + 2;
    const g = cv.getContext("2d");
    const at = (i, j) => { const ch = rows[j - 1]?.[i - 1]; return ch && pal[ch] ? ch : null; };
    for (let j = 0; j < h + 2; j++) for (let i = 0; i < w + 2; i++) {
      const ch = at(i, j);
      if (ch) g.fillStyle = pal[ch];
      else if (outline && N4.some(([a, b]) => { const k = at(i + a, j + b); return k && !skip.includes(k); })) g.fillStyle = OUT;
      else continue;
      g.fillRect(i, j, 1, 1);
    }
    return cv;
  }
  const merge = (base, over) => base.map((row, j) => {
    const o = over[j] || "";
    let out = "";
    for (let i = 0; i < Math.max(row.length, o.length); i++) out += o[i] && o[i] !== "." ? o[i] : row[i] || ".";
    return out;
  });
  const blank = (n) => Array(n).fill("");

  // pigeon, facing right
  const head = ["............ggg", "...........ggggg", "...........gggogbb", "...........ggggg", "............nnp", "...........npnnn"];
  const bodyWing = ["..........ggnnngg", ".......gggggggglll", "....dddddddgglllll", "..ddddddddddllllll", "dddd..dddddggggg", "dd......gggggggg"];
  // in flight the body is level and the head stretches forward
  const flyBody = ["...............ggg", "..............gggogbb", "...........nnpggggg", "........ggnpnnnggg", ".....gggggggnnllll", "..gggggggggglllll", "dddgggggggggglll", "dd...gggggggggg", ".......ggggggg"];
  const wingUp = ["....dd", "....ddd", ".....ddd", ".....dddd", "......dddd", "......ddddd", ".......dddd", ".......ddd", "........dd"];
  const wingDown = [...blank(7), "......ddddd", ".....dddddddd", "....ddddddddd", ".....dddddddd", "......dddddd", ".......ddddd", "........dddd", ".........ddd", "..........dd"];
  const flyBase = [...blank(4), ...flyBody, ...blank(6)];
  // pecking at the ground: head down in front, beak touching the floor
  const peck = [
    ...blank(11),
    "..........gggggnnn",
    ".......ggggggggllnnp",
    "....dddddddgglllllggg",
    "..ddddddddddllllllgogg",
    "dddd..dddddggggg..ggg",
    "dd......gggggggg...bb",
    "..........f..f.....b",
    ".........ff.ff.....b",
  ];
  const PW = 22, PH = 19;
  const pig = [
    [...blank(5), ...head, ...bodyWing, "..........f..f", ".........ff.ff"], // walk 1
    [...blank(5), ...head, ...bodyWing, "...........ff", "..........f..f"], // walk 2
    merge(flyBase, wingUp), // fly 1
    merge(flyBase, wingDown), // fly 2
    peck, // eat
  ].map((r) => sprite(r, { w: PW, h: PH }));

  // seagull, facing left: smooth round head, big yellow beak with an orange-red tip, grey back, black wingtips
  const gullHead = ["........wwww", "......wwwwwwww", ".....wwwwwwwwww", ".....wwwxwwwwww"];
  // egg-shaped body with a tail wedge out the back and soft shading under the belly
  const gull = [
    [".........................xx", "........................xxx", ".......................xxxs", ".....................sssss", "....................sssss",
      ...gullHead.map((r, i) => r.padEnd([19, 18, 16, 15][i], ".") + ["ssssss", "ssssss", "sssssss", "sssssss"][i]),
      "oyyyyywwwwwwwwwwssssssssssswww", "r.yyyywwwwwwwwwwwsssssssssswwwwwwwwl", ".....wwwwwwwwwwwwwwwwwwwwwwwwwwwwwl", ".....wwwwwwwwwwwwwwwwwwwwwwwwwww",
      "......wwwwwwwwwwwwwwwwwwwwwwwww", ".......cwwwwwwwwwwwwwwwwwwwwwc", ".........ccwwwwwwwwwwwwwwwcc", "............cccccccccccc"],
    [...blank(5), ...gullHead,
      "oyyyyywwwwwwwwwwssssssssssswww", "r.yyyywwwwwwwwwwwsssssssssswwwwwwwwl", ".....wwwwwwwwwwwwwssssssswwwwwwwwwl", ".....wwwwwwwwwwwwwssssssswwwwwww",
      "......wwwwwwwwwwwwsssssssswwwwww", ".......cwwwwwwwwwwssssssssswwc", ".........ccwwwwwwwsssssssssc", "............ccccccssssssss",
      "..................sssssss", "..................ssssss", "..................sssxx", "..................ssxx", "...................xx"],
  ].map((r) => sprite(r, { w: 36, h: 22 }));

  const clouds = [
    sprite(["..........www", "...www...wwwww", "..wwwww.wwwwwww", ".wwwwwwwwwwwwwwwww", "wwwwwwwwwwwwwwwwwwwww", "wwwwwwwwwwwwwwwwwwwwww", ".ccwwwwccccwwwwwccccw", "..cccccccccccccccccc"]),
    sprite(["....www", "..wwwwwww", ".wwwwwwwwww", "wwwwwwwwwwwww", ".ccccccccccc"]),
  ];
  const sun = sprite([".....uuuuuu", "...uuuuuuuuuu", "..uuuuuuuuuuuu", ".uuuuuuuuuuuuuu", ".uuuuuuuuuuuuuu", ...Array(6).fill("uuuuuuuuuuuuuuuu"),
    ".uuuuuuuuuuuuuu", ".uuuuuuuuuuuuuu", "..uuuuuuuuuuuu", "...uuuuuuuuuu", ".....uuuuuu"], { outline: false }); // flat, no rim
  const heartRows = [".mm.mm", "mqmmmmm", "mmmmmmm", ".mmmmm", "..mmm", "...m"];
  const heart = sprite(heartRows), heartEmpty = sprite(heartRows.map((r) => r.replace(/[mq]/g, "e")));
  const corn = sprite(["hyy", "yyy", ".y."]);
  const bread = sprite(["..CCCC..", ".CDDDDC.", "CDDDDDDC", "CDDDDDDC", "CDDDDDDC", "CCCCCCCC"]);
  // ball of trash (cardboard, paper, a green bottle, a red can) and the bits it bursts into
  const trash = sprite(["..xCCwx..", ".CCDwwnn.", "CDDCsnnnC", "rrCsssnCC", "rrwssCCDC", "CwwxCCDDr", ".CCwwrrr.", "..CCDCC..", "...xxx..."]);
  const junk = [sprite(["Cs", "nC"]), sprite(["wr", "rw"]), sprite(["nn", "Cn"])];
  const btnRows = (icon) => ["AAAAAAAAAAA", "aaaaaaaaaaa", ...icon, "aaaaaaaaaaa", "SSSSSSSSSSS"].map((r, j) => (j && j < 10 ? "A" + r.slice(1, 10) + "S" : r));
  const BTN = {
    close: btnRows(["aiaaaaaiaa", "aaiaaaiaaa", "aaaiaiaaaa", "aaaaiaaaaa", "aaaiaiaaaa", "aaiaaaiaaa", "aiaaaaaiaa"].map((r) => "a" + r)),
    sound: btnRows(["aaaaiaaaaa", "aaaiiaiaaa", "aiiiiaaiaa", "aiiiiaaiaa", "aiiiiaaiaa", "aaaiiaiaaa", "aaaaiaaaaa"].map((r) => "a" + r)),
    muted: btnRows(["aaaaiaaaaa", "aaaiiaaaaa", "aiiiiaiaia", "aiiiiaaiaa", "aiiiiaiaia", "aaaiiaaaaa", "aaaaiaaaaa"].map((r) => "a" + r)),
  };

  // 3x5 pixel font (wider M, N, W) with Polish accents added on top / below
  const FONT = {
    A: ".#.|#.#|###|#.#|#.#", B: "##.|#.#|##.|#.#|##.", C: ".##|#..|#..|#..|.##", D: "##.|#.#|#.#|#.#|##.", E: "###|#..|##.|#..|###",
    F: "###|#..|##.|#..|#..", G: ".##|#..|#.#|#.#|.##", H: "#.#|#.#|###|#.#|#.#", I: "###|.#.|.#.|.#.|###", J: "..#|..#|..#|#.#|.#.",
    K: "#.#|#.#|##.|#.#|#.#", L: "#..|#..|#..|#..|###", M: "#...#|##.##|#.#.#|#...#|#...#", N: "#..#|##.#|#.##|#..#|#..#",
    O: ".#.|#.#|#.#|#.#|.#.", P: "##.|#.#|##.|#..|#..", Q: ".#.|#.#|#.#|##.|.##", R: "##.|#.#|##.|#.#|#.#", S: ".##|#..|.#.|..#|##.",
    T: "###|.#.|.#.|.#.|.#.", U: "#.#|#.#|#.#|#.#|###", V: "#.#|#.#|#.#|#.#|.#.", W: "#...#|#...#|#.#.#|##.##|#...#", X: "#.#|#.#|.#.|#.#|#.#",
    Y: "#.#|#.#|.#.|.#.|.#.", Z: "###|..#|.#.|#..|###", Ł: ".#..|.##.|##..|.#..|.###",
    0: "###|#.#|#.#|#.#|###", 1: ".#.|##.|.#.|.#.|###", 2: "##.|..#|.#.|#..|###", 3: "##.|..#|.#.|..#|##.", 4: "#.#|#.#|###|..#|..#",
    5: "###|#..|##.|..#|##.", 6: ".##|#..|##.|#.#|.#.", 7: "###|..#|.#.|.#.|.#.", 8: ".#.|#.#|.#.|#.#|.#.", 9: ".#.|#.#|.##|..#|##.",
    " ": "..|..|..|..|..", ":": ".|#|.|#|.", ".": ".|.|.|.|#", ",": "..|..|..|.#|#.", "!": "#|#|#|.|#", "?": "##.|..#|.#.|...|.#.",
    "/": "..#|..#|.#.|#..|#..", "-": "...|...|###|...|...", "·": ".|.|#|.|.", "'": "#|#|.|.|.",
  };
  const ACC = { Ą: ["A", 7], Ę: ["E", 7], Ć: ["C", 0], Ń: ["N", 0], Ó: ["O", 0], Ś: ["S", 0], Ź: ["Z", 0], Ż: ["Z", -1] };
  function textRows(str) {
    const rows = blank(8);
    for (const ch of str.toUpperCase()) {
      const [base, mark] = ACC[ch] || [ch];
      const g = (FONT[base] || FONT[" "]).split("|"), w = g[0].length;
      const cell = Array.from({ length: 8 }, (_, j) => (g[j - 2] || ".".repeat(w)).split(""));
      if (mark === 0) cell[0][w - 1] = "#";
      if (mark === -1) cell[0][w >> 1] = "#";
      if (mark === 7) cell[7][w - 1] = "#";
      cell.forEach((r, j) => (rows[j] += r.join("") + "."));
    }
    return rows.map((r) => r.slice(0, -1));
  }
  const textW = (str) => textRows(str)[0].length;
  const tcache = new Map();
  function textSprite(str, color, k) {
    const key = `${str}|${color}|${k}`;
    if (!tcache.has(key)) {
      const rows = textRows(str).flatMap((r) => Array(k).fill([...r].map((c) => c.repeat(k)).join("")));
      tcache.set(key, sprite(rows, { pal: { "#": color } }));
    }
    return tcache.get(key);
  }
  function wrap(str, maxW, k = 1) {
    const lines = [];
    let line = "";
    for (const word of str.split(" ")) {
      const next = line ? line + " " + word : word;
      if (line && (textW(next) + 1) * k > maxW) { lines.push(line); line = word; } else line = next;
    }
    return [...lines, line];
  }

  // ---------- sound (Web Audio, no files) ----------
  let ac, muted = false;
  const canSound = () => !muted && (navigator.userActivation ? navigator.userActivation.hasBeenActive : true);
  const audio = () => { ac ||= new (window.AudioContext || window.webkitAudioContext)(); if (ac.state === "suspended") ac.resume(); return ac; };
  function tone(f0, f1, dur, type = "square", vol = 0.05, delay = 0) {
    if (!canSound()) return;
    const a = audio(), t = a.currentTime + delay, o = a.createOscillator(), g = a.createGain();
    o.type = type;
    o.frequency.setValueAtTime(f0, t);
    o.frequency.exponentialRampToValueAtTime(f1, t + dur);
    g.gain.setValueAtTime(vol, t);
    g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
    o.connect(g).connect(a.destination);
    o.start(t); o.stop(t + dur);
  }
  function noise(dur, vol = 0.05, delay = 0) {
    if (!canSound()) return;
    const a = audio(), buf = a.createBuffer(1, Math.ceil(a.sampleRate * dur), a.sampleRate), d = buf.getChannelData(0);
    for (let i = 0; i < d.length; i++) d[i] = (Math.random() * 2 - 1) * (1 - i / d.length);
    const src = a.createBufferSource(), g = a.createGain();
    src.buffer = buf; g.gain.value = vol;
    src.connect(g).connect(a.destination); src.start(a.currentTime + delay);
  }
  const sfx = {
    coo: () => { tone(340, 260, 0.18, "sine", 0.18); tone(310, 220, 0.28, "sine", 0.18, 0.2); },
    hover: () => { tone(420, 300, 0.12, "sine", 0.12); noise(0.06, 0.03, 0.02); noise(0.06, 0.03, 0.12); },
    flap: () => [0, 0.09, 0.18, 0.27].forEach((d) => noise(0.05, 0.04, d)),
    whoosh: () => noise(0.5, 0.06),
    shoot: () => tone(900, 320, 0.07, "square", 0.025),
    squawk: () => { tone(1300, 700, 0.12, "sawtooth", 0.02); tone(1100, 600, 0.14, "sawtooth", 0.02, 0.14); },
    hit: () => { tone(800, 160, 0.18, "sawtooth", 0.045); noise(0.12, 0.05); },
    hurt: () => tone(240, 60, 0.4, "square", 0.06),
    spit: () => { tone(260, 520, 0.1, "triangle", 0.08); noise(0.08, 0.04); },
    breadHit: () => tone(520, 380, 0.05, "square", 0.025),
    breadBreak: () => { noise(0.2, 0.07); tone(400, 120, 0.15, "triangle", 0.06); },
    burst: () => { noise(0.35, 0.1); tone(220, 50, 0.3, "square", 0.06); },
    splash: () => { noise(0.45, 0.09); tone(500, 90, 0.35, "sine", 0.1); },
    start: () => [392, 523, 659, 784].forEach((f, i) => tone(f, f, 0.1, "square", 0.035, i * 0.08)),
    over: () => [523, 415, 330, 220].forEach((f, i) => tone(f, f * 0.97, 0.22, "triangle", 0.09, i * 0.16)),
  };

  // ---------- the pigeon on the page ----------
  const PX = matchMedia("(max-width: 760px)").matches ? 2 : 3, WPX = (PW + 2) * PX, HPX = (PH + 2) * PX; // a bit smaller on phones
  const headerInner = document.querySelector(".header-inner");
  const titleEl = document.querySelector("#main h1"); // top perch on phones, where the header has no room
  const walker = document.createElement("button");
  walker.type = "button";
  walker.className = "pigeon-walker";
  walker.setAttribute("aria-label", T.hint);
  const wc = document.createElement("canvas");
  wc.width = PW + 2; wc.height = PH + 2;
  walker.append(wc);
  const wx = wc.getContext("2d");
  const reduce = matchMedia("(prefers-reduced-motion: reduce)").matches;
  let eat = false, state = "walk", perch = null, rng = [0, 0], x = 0, dir = 1, wait = 0, t = 0, flapT = 0;
  let fx = 0, fy = 0, vx = 0, vy = 0, frame = -1, last = 0, looping = false, visible = true;

  walker.style.width = WPX + "px";
  walker.style.height = HPX + "px";
  // home = which end of the page the pigeon lives at; it flies down when you leave the top and back up when you return
  let home = "bottom", armed = false, lastFlight = -1e9, goingUp = false, landEl = null, targetY = 0, baseX = 0;

  function rangeOf(p) {
    if (p === footer) return [0, p.clientWidth - WPX];
    if (p === titleEl) {
      // project pages have a small label ("Solo project") right above the title: walk to the right of its text
      const label = p.previousElementSibling, r = document.createRange();
      if (label) r.selectNodeContents(label);
      const lo = label ? r.getBoundingClientRect().right - p.getBoundingClientRect().left + 8 : 0;
      return [Math.max(0, lo), p.clientWidth - WPX];
    }
    const base = headerInner.getBoundingClientRect().left;
    const nav = headerInner.querySelector(".nav");
    const right = (nav && nav.offsetParent ? nav : headerInner.querySelector(".header-actions")).getBoundingClientRect().left;
    return [headerInner.querySelector(".brand").getBoundingClientRect().right - base + 12, right - base - 12 - WPX];
  }
  // where the pigeon sits at the top: the header gap if there is room, else on top of the page title
  function topSpot() {
    if (headerInner) { const [a, b] = rangeOf(headerInner); if (b - a >= 10) return headerInner; }
    return titleEl && titleEl.clientWidth > WPX ? titleEl : null;
  }
  const measure = () => (rng = rangeOf(perch));
  function setPerch(p, nx) {
    perch = p;
    walker.classList.remove("flying");
    walker.classList.toggle("on-top", p === headerInner);
    if (p === titleEl) p.style.position = "relative";
    p.append(walker);
    measure();
    x = nx ?? rng[0] + Math.random() * Math.max(0, rng[1] - rng[0]);
  }
  function launch(up) {
    lastFlight = performance.now();
    landEl = up ? topSpot() : null;
    if (reduce) { setPerch(landEl || footer); return; }
    const fromPerch = !up && perch !== footer;
    const r = walker.getBoundingClientRect();
    document.body.append(walker);
    walker.classList.remove("on-top");
    walker.classList.add("flying");
    state = "fly"; goingUp = up;
    if (up) {
      // come up from below the screen and aim at the top perch
      let lo = 0, hi = innerWidth - WPX;
      if (landEl) {
        const hr = landEl.getBoundingClientRect(), [a, b] = rangeOf(landEl);
        baseX = hr.left; targetY = (landEl === headerInner ? hr.bottom : hr.top) - HPX; lo = baseX + a; hi = baseX + b;
      }
      fx = lo + Math.random() * Math.max(0, hi - lo); fy = innerHeight + 10; vy = -340; vx = 0;
    } else {
      if (fromPerch) { fx = r.left; fy = r.top; vy = -30; }
      else { fx = innerWidth * (0.5 + Math.random() * 0.3); fy = -HPX; dir = -1; vy = 40; }
      vx = dir * (70 + Math.random() * 50);
    }
    sfx.flap();
    kick();
  }
  function kick() { if (!looping) { looping = true; last = 0; requestAnimationFrame(tick); } }
  function tick(now) {
    if (game || !(visible || state === "fly")) { looping = false; return; }
    const dt = Math.min(0.05, (now - (last || now)) / 1000);
    last = now;
    if (flapT > 0) flapT -= dt;
    if (state === "fly" && goingUp) {
      fy += vy * dt;
      fx += Math.sin(now / 250) * 20 * dt; // a little side-to-side wobble
      if (landEl && fy <= targetY) { setPerch(landEl, Math.max(rng[0], Math.min(rng[1], fx - baseX))); state = "walk"; wait = 0.8; }
      else if (fy < -HPX - 10) { setPerch(footer); state = "walk"; }
      else walker.style.transform = `translate(${fx}px, ${fy}px) scaleX(${dir})`;
    } else if (state === "fly") {
      vy = Math.min(vy + 220 * dt, 230);
      fx += vx * dt; fy += vy * dt;
      const maxX = innerWidth - WPX;
      if (fx < 0 || fx > maxX) { fx = Math.max(0, Math.min(maxX, fx)); vx = -vx; dir = -dir; }
      const fr = footer.getBoundingClientRect();
      if (vy > 0 && fr.top < innerHeight && fy + HPX >= fr.top) { setPerch(footer, Math.max(0, Math.min(footer.clientWidth - WPX, fx - fr.left))); state = "walk"; wait = 0.8; }
      else if (fy > innerHeight + 10) { setPerch(footer); state = "walk"; }
      else walker.style.transform = `translate(${fx}px, ${fy}px) scaleX(${dir})`;
    }
    if (state !== "fly") {
      const [a, b] = rng;
      if (flapT > 0 || wait > 0) wait -= flapT > 0 ? 0 : dt;
      else if (b > a) {
        x += dir * 26 * dt; t += dt;
        if (x < a || x > b) { x = Math.max(a, Math.min(b, x)); dir = -dir; }
        if (Math.random() < dt * 0.3) { wait = 0.8 + Math.random() * 2; eat = Math.random() < 0.65; }
        else if (Math.random() < dt * 0.08) dir = -dir;
      }
      x = b < a ? a : Math.max(a, Math.min(b, x));
      walker.style.transform = `translateX(${x}px) scaleX(${dir})`;
    }
    const f = state === "fly" || flapT > 0 ? 2 + (Math.floor(now / 90) % 2) : wait > 0 ? (eat && Math.floor(now / 200) % 2 ? 4 : 0) : Math.floor(t * 6) % 2;
    if (f !== frame) { wx.clearRect(0, 0, wc.width, wc.height); wx.drawImage(pig[f], 0, 0); frame = f; }
    requestAnimationFrame(tick);
  }

  // start at the top perch if we're at the top of the page, else on the footer
  const start = scrollY < 60 && topSpot();
  if (start) { home = "top"; setPerch(start); }
  else { setPerch(footer); armed = scrollY > 400; }
  // only fly on big moves (leaving the top / coming back to it), at most once every 4 s
  addEventListener("scroll", () => {
    if (scrollY > 400) armed = true;
    if (state === "fly" || game || performance.now() - lastFlight < 4000) return;
    if (home === "top" && scrollY > 80) { home = "bottom"; launch(false); }
    else if (home === "bottom" && armed && scrollY < 40) { home = "top"; armed = false; launch(true); }
  }, { passive: true });
  addEventListener("resize", () => {
    if (state === "fly") return;
    measure();
    if (perch !== footer && rng[1] < rng[0]) setPerch(topSpot() || footer); // top perch got too narrow
  });
  new IntersectionObserver(([e]) => { visible = e.isIntersecting; if (visible) kick(); }).observe(walker);
  kick();

  walker.addEventListener("pointerenter", () => {
    if (state === "fly" || flapT > 0) return;
    flapT = 0.7;
    walker.classList.add("hop");
    setTimeout(() => walker.classList.remove("hop"), 700);
    sfx.hover();
    kick();
  });
  walker.addEventListener("click", () => {
    if (game) return;
    sfx.coo();
    const r = walker.getBoundingClientRect();
    setTimeout(() => openGame(r.left + r.width / 2, r.top + r.height / 2), 300);
  });

  // ---------- the game ----------
  let game = null;
  function openGame(cx, cy) {
    sfx.whoosh();
    const ov = document.createElement("div");
    ov.className = "pg-overlay";
    ov.style.setProperty("--cx", Math.max(0, Math.min(innerWidth, cx)) + "px");
    ov.style.setProperty("--cy", Math.max(0, Math.min(innerHeight, cy)) + "px");
    ov.innerHTML = `<canvas aria-label="${T.title}"></canvas><button type="button" class="pg-btn pg-mute" aria-label="${T.mute}" aria-pressed="false"></button><button type="button" class="pg-btn pg-close" aria-label="${T.close}"></button>`;
    document.body.append(ov);
    document.documentElement.style.overflow = "hidden";
    requestAnimationFrame(() => requestAnimationFrame(() => ov.classList.add("open")));

    const cv = ov.querySelector("canvas"), ctx = cv.getContext("2d");
    const buf = document.createElement("canvas"), b = buf.getContext("2d");
    const muteBtn = ov.querySelector(".pg-mute"), closeBtn = ov.querySelector(".pg-close");
    const btnImg = (k) => `url(${sprite(BTN[k]).toDataURL()})`;
    closeBtn.style.backgroundImage = btnImg("close");
    const setMuteImg = () => (muteBtn.style.backgroundImage = btnImg(muted ? "muted" : "sound"));
    setMuteImg();

    let W = 320, H = 180, s = 1, raf = 0, last = 0, best = 0;
    try { best = +localStorage.getItem("pigeonBest") || 0; } catch {}
    const S = { mode: "title", score: 0, lives: 3, px: 30, py: 80, tx: 30, ty: 80, crumbs: [], breads: [], gulls: [], parts: [], clouds: [], spawn: 0.5, cool: 0, inv: 0, shake: 0, t: 0, fire: false, keys: {} };
    const sea = () => H - 14;

    function resize() {
      const dpr = window.devicePixelRatio || 1;
      cv.width = Math.round(innerWidth * dpr); cv.height = Math.round(innerHeight * dpr);
      s = Math.max(1, Math.floor(Math.min(cv.width, cv.height) / 180)); // whole-number pixel scale keeps pixels even
      W = Math.ceil(cv.width / s); H = Math.ceil(cv.height / s);
      buf.width = W; buf.height = H;
      const u = s / dpr; // one game pixel in CSS px
      for (const [btn, right] of [[closeBtn, 4], [muteBtn, 20]]) Object.assign(btn.style, { width: 13 * u + "px", height: 13 * u + "px", top: 4 * u + "px", right: right * u + "px" });
      if (!S.clouds.length) S.clouds = Array.from({ length: 6 }, (_, i) => ({ x: Math.random() * W, y: 6 + Math.random() * (H * 0.45), k: i % 2, v: 4 + Math.random() * 6 }));
    }
    resize();
    S.py = S.ty = H / 2 - 10;

    function start() {
      Object.assign(S, { mode: "play", score: 0, lives: 3, crumbs: [], breads: [], gulls: [], parts: [], spawn: 0.8, inv: 1 });
      sfx.start();
    }
    const poof = (x, y, n, col, up = 0.8) => { for (let i = 0; i < n; i++) S.parts.push({ x, y, vx: (Math.random() - 0.5) * 90, vy: (Math.random() - up) * 80, life: 0.5 + Math.random() * 0.4, col }); };
    const hitBox = (ax, ay, aw, ah, bx, by, bw, bh) => ax < bx + bw && ax + aw > bx && ay < by + bh && ay + ah > by;
    // the trash ball pops in mid-air into a ring of small bits
    function burst(br) {
      br.dead = true; S.shake = Math.max(S.shake, 0.15);
      poof(br.x + 5, br.y + 5, 14, "#b9742f", 0.5); sfx.burst();
      for (let i = 0, a0 = Math.random() * 6; i < 7; i++) {
        const a = a0 + (i / 7) * Math.PI * 2;
        S.breads.push({ x: br.x + 3, y: br.y + 3, vx: Math.cos(a) * 60 + br.vx * 0.3, vy: Math.sin(a) * 60 + br.vy * 0.3, hp: 1, pts: 2, img: junk[i % 3] });
      }
    }
    function hurt(water) {
      S.lives--; S.inv = 1.5; S.shake = 0.3;
      if (water) { poof(S.px + 10, sea(), 14, "#7cc4ee", 1.2); sfx.splash(); S.py = S.ty = sea() - 50; }
      else { poof(S.px + 10, S.py + 10, 10, "#9aa3b0"); sfx.hurt(); }
      if (S.lives <= 0) {
        S.mode = "over"; S.fire = false;
        if (S.score > best) { best = S.score; try { localStorage.setItem("pigeonBest", best); } catch {} }
        setTimeout(sfx.over, 250);
      }
    }

    function update(dt) {
      S.t += dt;
      const play = S.mode === "play";
      for (const c of S.clouds) { c.x -= c.v * dt; if (c.x < -30) { c.x = W + Math.random() * 40; c.y = 6 + Math.random() * (H * 0.45); } }
      if (play) {
        const k = S.keys, sp = 140 * dt;
        if (k.ArrowUp || k.KeyW) S.ty -= sp;
        if (k.ArrowDown || k.KeyS) S.ty += sp;
        if (k.ArrowLeft || k.KeyA) S.tx -= sp;
        if (k.ArrowRight || k.KeyD) S.tx += sp;
        S.tx = Math.max(0, Math.min(W * 0.6, S.tx));
        S.ty = Math.max(0, Math.min(H - 12, S.ty));
        const e = Math.min(1, dt * 12);
        S.px += (S.tx - S.px) * e; S.py += (S.ty - S.py) * e;
        S.cool -= dt; S.inv -= dt;
        if ((S.fire || k.Space) && S.cool <= 0) { S.crumbs.push({ x: S.px + 20, y: S.py + 4 }); S.cool = 0.17; sfx.shoot(); }
        if (S.inv <= 0 && S.py + 14 >= sea()) hurt(true);
      } else { S.px = W / 2 - 11; S.py = H / 2 - 50 + Math.sin(S.t * 2) * 3; }
      S.shake = Math.max(0, S.shake - dt);
      for (const c of S.crumbs) c.x += 230 * dt;
      S.crumbs = S.crumbs.filter((c) => c.x < W + 4);

      S.spawn -= dt;
      if (S.spawn <= 0) {
        const y = 4 + Math.random() * (H - 50);
        S.gulls.push({ x: W + 4, y, base: y, vx: -(38 + Math.random() * 30 + S.score * 0.12), ph: Math.random() * 6, amp: 4 + Math.random() * 14, dive: play && Math.random() < 0.35,
          // from 100 points some gulls carry bread and spit it at you once; from 500 some throw a ball of trash instead
          carry: play && S.score >= 500 && Math.random() < 0.1 ? trash : play && S.score >= 100 && Math.random() < Math.min(0.45, 0.25 + S.score / 2000) ? bread : null,
          fireAt: W * (0.45 + Math.random() * 0.35) });
        S.spawn = Math.max(0.3, 1.4 - S.score / 700) * (0.6 + Math.random() * 0.8) * (play ? 1 : 2);
        if (play && Math.random() < 0.3) sfx.squawk();
      }
      // bread drifts slowly, takes 3 corn hits to break; trash balls burst when their fuse runs out or when shot
      for (const br of S.breads) {
        br.x += br.vx * dt; br.y += br.vy * dt;
        if (br.fuse !== undefined && !br.dead && (br.fuse -= dt) <= 0) burst(br);
        if (!play) continue;
        const w = br.img.width, h = br.img.height;
        for (const c of S.crumbs) {
          if (c.dead || br.dead || !hitBox(c.x, c.y, 5, 5, br.x, br.y, w, h)) continue;
          c.dead = true; br.hp--; poof(br.x + w / 2, br.y + h / 2, 3, "#f3d59a");
          if (br.hp > 0) sfx.breadHit();
          else if (br.fuse !== undefined) { S.score += br.pts; burst(br); }
          else { br.dead = true; S.score += br.pts; poof(br.x + w / 2, br.y + h / 2, 10, "#b9742f"); sfx.breadBreak(); }
        }
        if (!br.dead && S.inv <= 0 && hitBox(S.px + 3, S.py + 8, 17, 6, br.x + 1, br.y + 1, w - 2, h - 2)) { br.dead = true; hurt(false); }
      }
      S.breads = S.breads.filter((br) => !br.dead && br.x > -10 && br.x < W + 10 && br.y > -10 && br.y < H);
      for (const g of S.gulls) {
        g.x += g.vx * dt; g.ph += dt * 3;
        if (g.dive && g.x < W * 0.8) g.base += Math.sign(S.py - g.base) * 28 * dt;
        g.base = Math.min(g.base, sea() - 38);
        g.y = g.base + Math.sin(g.ph) * g.amp;
        if (!play) continue;
        if (g.carry && g.x < g.fireAt && g.x > S.px + 30) {
          const t = g.carry === trash, v = t ? 55 : 45;
          const bx = g.x - 8, by = g.y + 6, dx = S.px + 10 - bx, dy = S.py + 8 - by, d = Math.hypot(dx, dy) || 1;
          S.breads.push({ x: bx, y: by, vx: (dx / d) * v, vy: (dy / d) * v, img: g.carry, hp: t ? 1 : 3, pts: 5, fuse: t ? 0.7 + Math.random() * 0.4 : undefined });
          g.carry = null; sfx.spit();
        }
        for (const c of S.crumbs) {
          if (!c.dead && hitBox(c.x, c.y, 5, 5, g.x + 1, g.y + 6, 34, 12)) {
            c.dead = g.dead = true; S.score += 10; poof(g.x + 17, g.y + 14, 12, "#f6f8fa"); sfx.hit();
          }
        }
        if (!g.dead && S.mode === "play" && S.inv <= 0 && hitBox(S.px + 3, S.py + 8, 17, 6, g.x + 5, g.y + 11, 27, 6)) { g.dead = true; hurt(false); }
      }
      S.crumbs = S.crumbs.filter((c) => !c.dead);
      S.gulls = S.gulls.filter((g) => !g.dead && g.x > -40);
      for (const p of S.parts) { p.x += p.vx * dt; p.y += p.vy * dt; p.vy += 140 * dt; p.life -= dt; }
      S.parts = S.parts.filter((p) => p.life > 0);
    }

    const text = (str, x, y, { color = "#ffffff", k = 1, align = "center" } = {}) => {
      const c = textSprite(str, color, k);
      b.drawImage(c, Math.round(align === "center" ? x - c.width / 2 : x), Math.round(y));
      return c.height;
    };
    function draw() {
      const top = sea(), sky = b.createLinearGradient(0, 0, 0, top);
      sky.addColorStop(0, "#4fa9dc"); sky.addColorStop(1, "#b4def5");
      b.fillStyle = sky; b.fillRect(0, 0, W, top); // drawn at game-pixel resolution, so it stays pixel-crisp
      b.drawImage(sun, W - 70, 20);
      for (const c of S.clouds) b.drawImage(clouds[c.k], Math.round(c.x), Math.round(c.y));
      for (const g of S.gulls) {
        b.drawImage(gull[Math.floor(g.ph * 1.5) % 2], Math.round(g.x), Math.round(g.y));
        if (g.carry) b.drawImage(g.carry, Math.round(g.x - 8), Math.round(g.y + 6));
      }
      // a trash ball about to pop shakes
      for (const br of S.breads) b.drawImage(br.img, Math.round(br.x) + (br.fuse < 0.25 ? Math.round(Math.random() * 2 - 1) : 0), Math.round(br.y));
      for (const c of S.crumbs) b.drawImage(corn, Math.round(c.x), Math.round(c.y));
      if (S.mode !== "over" && !(S.inv > 0 && S.mode === "play" && Math.floor(S.t * 10) % 2)) b.drawImage(pig[2 + (Math.floor(S.t * 9) % 2)], Math.round(S.px), Math.round(S.py));
      b.fillStyle = OUT; b.fillRect(0, top, W, 1);
      b.fillStyle = "#2f7fb5"; b.fillRect(0, top + 1, W, 6);
      b.fillStyle = "#25689a"; b.fillRect(0, top + 7, W, H - top - 7);
      b.fillStyle = "#7cc4ee";
      const o1 = Math.floor(S.t * 10) % 12, o2 = Math.floor(S.t * 6) % 16;
      for (let x = -16; x < W + 16; x += 12) b.fillRect(x + o1, top + 3, 4, 1);
      for (let x = -16; x < W + 16; x += 16) b.fillRect(x - o2, top + 9, 5, 1);
      for (const p of S.parts) { b.fillStyle = p.col; b.fillRect(Math.round(p.x), Math.round(p.y), 2, 2); }

      if (S.mode === "play") {
        text(`${T.score} ${S.score}`, 3, 1, { align: "left" });
        for (let i = 0; i < 3; i++) b.drawImage(i < S.lives ? heart : heartEmpty, 4 + i * 10, 12);
      } else {
        const maxW = W - 12, k = (textW(S.mode === "title" ? T.title : T.over) + 2) * 2 <= maxW ? 2 : 1;
        let y = Math.round(H / 2 - 22);
        for (const line of wrap(S.mode === "title" ? T.title : T.over, maxW, k)) y += text(line, W / 2, y, { color: "#f5b85c", k }) - 2 * k;
        y += 2;
        if (S.mode === "over") y += text(`${T.score} ${S.score} · ${T.best} ${best}`, W / 2, y);
        else if (best) y += text(`${T.best} ${best}`, W / 2, y);
        y += text(S.mode === "title" ? T.start : T.again, W / 2, y, { color: "#ffd98f" });
        if (S.mode === "title") for (const line of wrap(W < 260 ? T.howTouch : T.how, maxW)) y += text(line, W / 2, y) - 2;
      }

      ctx.imageSmoothingEnabled = false;
      const sh = S.shake > 0 ? Math.round((Math.random() - 0.5) * 4) * s : 0;
      ctx.drawImage(buf, sh, sh, W * s, H * s);
    }

    function frame(now) {
      const dt = Math.min(0.05, (now - (last || now)) / 1000);
      last = now;
      update(dt); draw();
      raf = requestAnimationFrame(frame);
    }
    raf = requestAnimationFrame(frame);

    // input
    const toGame = (e) => {
      const r = cv.getBoundingClientRect(), k = cv.width / r.width / s;
      S.tx = (e.clientX - r.left) * k - 10;
      S.ty = (e.clientY - r.top) * k - 10 - (e.pointerType === "touch" ? 22 : 0);
    };
    cv.addEventListener("pointermove", toGame);
    cv.addEventListener("pointerdown", (e) => {
      toGame(e);
      if (S.mode !== "play") { start(); S.px = S.tx; S.py = S.ty; }
      S.fire = true;
      try { cv.setPointerCapture(e.pointerId); } catch {}
    });
    const stopFire = () => (S.fire = false);
    cv.addEventListener("pointerup", stopFire);
    cv.addEventListener("pointercancel", stopFire);
    muteBtn.addEventListener("click", () => { muted = !muted; muteBtn.setAttribute("aria-pressed", muted); setMuteImg(); });
    closeBtn.addEventListener("click", close);
    const onKey = (e) => {
      const down = e.type === "keydown";
      if (down && e.code === "Escape") return close();
      if (down && e.code === "KeyM") return muteBtn.click();
      if (["Space", "ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight"].includes(e.code)) e.preventDefault();
      if (down && S.mode !== "play" && (e.code === "Space" || e.code === "Enter")) return start();
      S.keys[e.code] = down;
    };
    addEventListener("keydown", onKey);
    addEventListener("keyup", onKey);
    addEventListener("resize", resize);

    function close() {
      cancelAnimationFrame(raf);
      removeEventListener("keydown", onKey);
      removeEventListener("keyup", onKey);
      removeEventListener("resize", resize);
      sfx.whoosh();
      ov.classList.remove("open");
      setTimeout(() => {
        ov.remove();
        document.documentElement.style.overflow = "";
        game = null;
        walker.focus({ preventScroll: true });
        kick();
      }, 600);
    }
    game = { close };
  }
})();
