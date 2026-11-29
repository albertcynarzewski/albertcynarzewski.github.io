// Click-to-load YouTube: swap the thumbnail link for the player only when clicked.
document.addEventListener("click", (e) => {
  const link = e.target.closest(".yt-link");
  if (link) {
    const box = link.closest(".yt");
    if (!box || box.querySelector("iframe")) return;
    e.preventDefault();
    const f = document.createElement("iframe");
    f.src = `https://www.youtube-nocookie.com/embed/${box.dataset.yt}?autoplay=1&rel=0`;
    f.title = box.dataset.title || "YouTube video";
    f.allow = "accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture";
    f.allowFullscreen = true;
    box.replaceChildren(f);
    f.focus();
    return;
  }

  const copy = e.target.closest("[data-copy]");
  if (copy) {
    const text = copy.dataset.copy;
    const done = () => {
      const label = copy.textContent;
      copy.textContent = copy.dataset.done || "Copied";
      setTimeout(() => (copy.textContent = label), 1600);
    };
    if (navigator.clipboard) {
      navigator.clipboard.writeText(text).then(done, () => selectEmail());
    } else selectEmail();
  }
});

// Hero HUD: "Your age +12s", a nod to Every Second You Get Older.
const age = document.querySelector("[data-age]");
if (age) {
  const start = Date.now();
  setInterval(() => {
    age.textContent = `+${Math.floor((Date.now() - start) / 1000)}s`;
  }, 1000);
}

// Image viewer for screenshot galleries and photo rows.
// Arrow keys or buttons: previous / next. Esc, the close button or a click outside the image: close.
// Wheel, double-click, +/- or pinch: zoom. Drag: move around a zoomed image. Swipe: previous / next.
const viewer = (() => {
  const pl = document.documentElement.lang === "pl";
  const L = pl
    ? { close: "Zamknij", prev: "Poprzednie", next: "Następne", hint: "← → przełączaj · kółko lub dwuklik: powiększ · Esc: zamknij" }
    : { close: "Close", prev: "Previous", next: "Next", hint: "← → switch · wheel or double-click: zoom · Esc: close" };
  const d = document.createElement("dialog");
  d.className = "viewer";
  d.setAttribute("aria-label", pl ? "Podgląd zdjęcia" : "Image viewer");
  d.innerHTML = `<div class="viewer-stage"><img alt="" draggable="false"></div>
    <button class="viewer-btn viewer-close" type="button" aria-label="${L.close}">✕</button>
    <button class="viewer-btn viewer-prev" type="button" aria-label="${L.prev}">‹</button>
    <button class="viewer-btn viewer-next" type="button" aria-label="${L.next}">›</button>
    <p class="viewer-bar"><span class="viewer-count"></span><span class="viewer-hint">${L.hint}</span></p>`;
  document.body.append(d);
  const stage = d.querySelector(".viewer-stage");
  const img = d.querySelector("img");
  const count = d.querySelector(".viewer-count");
  let items = [], i = 0, s = 1, x = 0, y = 0;
  const pts = new Map();
  let drag = null, pinch = null, swipe = null, moved = false;

  const clamp = () => {
    const mx = Math.max(0, (img.offsetWidth * s - innerWidth) / 2 + 40);
    const my = Math.max(0, (img.offsetHeight * s - innerHeight) / 2 + 40);
    x = Math.min(mx, Math.max(-mx, x));
    y = Math.min(my, Math.max(-my, y));
  };
  const apply = (animate = true) => {
    if (s <= 1) { s = 1; x = 0; y = 0; }
    clamp();
    img.style.transition = animate ? "" : "none";
    img.style.transform = `translate(${x}px, ${y}px) scale(${s})`;
    d.classList.toggle("is-zoomed", s > 1);
  };
  // zoom to scale n, keeping the point (cx, cy) on screen where it is
  const zoomAt = (n, cx = innerWidth / 2, cy = innerHeight / 2, animate = true) => {
    n = Math.min(5, Math.max(1, n));
    const px = cx - innerWidth / 2, py = cy - innerHeight / 2;
    x = px - ((px - x) * n) / s;
    y = py - ((py - y) * n) / s;
    s = n;
    apply(animate);
  };
  const show = (n) => {
    i = (n + items.length) % items.length;
    const a = items[i], thumb = a.querySelector("img");
    s = 1; apply(false);
    img.src = a.href;
    img.alt = thumb ? thumb.alt : "";
    count.textContent = items.length > 1 ? `${i + 1} / ${items.length}` : "";
    d.classList.toggle("is-single", items.length < 2);
  };
  const open = (list, n) => {
    items = list;
    show(n);
    document.documentElement.classList.add("viewer-open");
    d.showModal();
  };
  // Clean up here rather than in the dialog's "close" event, which can fire late or not at all in background tabs.
  const close = () => {
    if (d.open) d.close();
    document.documentElement.classList.remove("viewer-open");
    items[i]?.focus();
  };
  d.addEventListener("cancel", (e) => { e.preventDefault(); close(); }); // Esc

  d.querySelector(".viewer-close").onclick = close;
  d.querySelector(".viewer-prev").onclick = () => show(i - 1);
  d.querySelector(".viewer-next").onclick = () => show(i + 1);
  // a click anywhere except the image or a button closes the viewer
  stage.addEventListener("click", (e) => { if (e.target !== img && !moved) close(); });
  img.addEventListener("click", (e) => e.stopPropagation());
  img.addEventListener("dblclick", (e) => (s > 1 ? (s = 1, apply()) : zoomAt(2.5, e.clientX, e.clientY)));
  d.addEventListener("keydown", (e) => {
    if (e.key === "ArrowLeft") show(i - 1);
    else if (e.key === "ArrowRight") show(i + 1);
    else if (e.key === "+" || e.key === "=") zoomAt(s * 1.5);
    else if (e.key === "-") zoomAt(s / 1.5);
    else if (e.key === "0") { s = 1; apply(); }
    else return;
    e.preventDefault();
  });
  d.addEventListener("wheel", (e) => {
    e.preventDefault();
    zoomAt(s * Math.exp(-e.deltaY * 0.0015), e.clientX, e.clientY, false);
  }, { passive: false });

  stage.addEventListener("pointerdown", (e) => {
    if (e.target.closest(".viewer-btn")) return;
    pts.set(e.pointerId, { x: e.clientX, y: e.clientY });
    moved = false;
    if (pts.size === 2) {
      const [a, b] = [...pts.values()];
      pinch = { dist: Math.hypot(a.x - b.x, a.y - b.y), s };
      drag = swipe = null;
    } else if (s > 1) {
      drag = { x: e.clientX - x, y: e.clientY - y };
      stage.setPointerCapture(e.pointerId);
    } else {
      swipe = { x: e.clientX, y: e.clientY };
    }
  });
  stage.addEventListener("pointermove", (e) => {
    if (!pts.has(e.pointerId)) return;
    pts.set(e.pointerId, { x: e.clientX, y: e.clientY });
    if (pinch && pts.size === 2) {
      const [a, b] = [...pts.values()];
      moved = true;
      zoomAt(pinch.s * Math.hypot(a.x - b.x, a.y - b.y) / pinch.dist, (a.x + b.x) / 2, (a.y + b.y) / 2, false);
    } else if (drag) {
      x = e.clientX - drag.x; y = e.clientY - drag.y;
      if (Math.abs(e.movementX) + Math.abs(e.movementY) > 0) moved = true;
      apply(false);
    }
  });
  const up = (e) => {
    if (swipe && pts.size === 1) {
      const dx = e.clientX - swipe.x, dy = e.clientY - swipe.y;
      if (Math.abs(dx) > 50 && Math.abs(dx) > Math.abs(dy) * 1.5) { moved = true; show(i + (dx < 0 ? 1 : -1)); }
    }
    pts.delete(e.pointerId);
    if (pts.size < 2) pinch = null;
    if (!pts.size) { drag = swipe = null; setTimeout(() => (moved = false)); }
  };
  stage.addEventListener("pointerup", up);
  stage.addEventListener("pointercancel", up);
  addEventListener("resize", () => d.open && apply(false));

  // gallery and photo-row links open here instead of on a bare image page
  document.addEventListener("click", (e) => {
    const a = e.target.closest(".gallery a, .more-shots a");
    if (!a || e.ctrlKey || e.metaKey || e.shiftKey || e.button !== 0) return;
    e.preventDefault();
    const list = [...a.closest("ul").querySelectorAll("a")];
    open(list, list.indexOf(a));
  });
  return { open };
})();

function selectEmail() {
  const el = document.querySelector(".email");
  if (!el) return;
  const r = document.createRange();
  r.selectNodeContents(el);
  const s = getSelection();
  s.removeAllRanges();
  s.addRange(r);
}
