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
    const s = Math.floor((Date.now() - start) / 1000);
    age.textContent = s < 60 ? `+${s}s` : `+${Math.floor(s / 60)}m ${s % 60}s`;
  }, 1000);
}

function selectEmail() {
  const el = document.querySelector(".email");
  if (!el) return;
  const r = document.createRange();
  r.selectNodeContents(el);
  const s = getSelection();
  s.removeAllRanges();
  s.addRange(r);
}
