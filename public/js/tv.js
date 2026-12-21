// Nostalgia Box - playback, on-screen display, guide and keyboard control.
// Ruby decides what's on; this file only plays it and listens for keys.

(() => {
  const body = document.body;
  const channels = JSON.parse(body.dataset.channels); // [{number, name}, ...]
  const current = Number(body.dataset.channel);
  const pageLoadedAt = performance.now();

  // ---------- playback ----------

  const video = document.getElementById("tv");
  const startHint = document.getElementById("click-to-start");

  function startPlayback() {
    if (!video) return;
    video.play().then(
      () => (startHint.hidden = true),
      () => (startHint.hidden = false), // autoplay blocked until a key/click
    );
  }

  if (video) {
    const elapsed = Number(video.dataset.elapsed) || 0;

    // Jump to "live", counting the time the page took to load too
    video.addEventListener("loadedmetadata", () => {
      video.currentTime = elapsed + (performance.now() - pageLoadedAt) / 1000;
      startPlayback();
    });

    // Episode over: ask the server what's on now (next short, dead air, ...)
    video.addEventListener("ended", () => location.reload());

    // If the file fails to load, try again shortly
    video.addEventListener("error", () =>
      setTimeout(() => location.reload(), 5000),
    );

    document.addEventListener("click", startPlayback);
  }

  // Dead air: come back when the next show starts
  const deadAir = document.getElementById("dead-air");
  if (deadAir) {
    const seconds = Math.max(1, Number(deadAir.dataset.retryIn) || 30);
    setTimeout(() => location.reload(), (seconds + 1) * 1000);
  }

  // ---------- on-screen display ----------

  const osd = document.getElementById("osd");
  const osdNumber = document.getElementById("osd-number");
  const osdName = document.getElementById("osd-name");
  let osdTimer = null;

  function showOsd(number, name, ms = 3000) {
    osdNumber.textContent = number;
    osdName.textContent = name;
    osd.classList.add("is-visible");
    clearTimeout(osdTimer);
    if (ms) osdTimer = setTimeout(() => osd.classList.remove("is-visible"), ms);
  }

  const here = channels.find((ch) => ch.number === current);
  showOsd(current, here ? here.name : "");

  // ---------- tuning ----------

  function tune(number) {
    location.href = `/watch/${number}`;
  }

  function step(direction) {
    const i = channels.findIndex((ch) => ch.number === current);
    const next = channels[(i + direction + channels.length) % channels.length];
    if (next.number !== current) tune(next.number);
  }

  // Number keys: type "1" then "2" for channel 12. Tunes after 2 digits,
  // after Enter, or after a short pause.
  let digits = "";
  let digitTimer = null;

  function commitDigits() {
    clearTimeout(digitTimer);
    const number = Number(digits);
    digits = "";
    const target = channels.find((ch) => ch.number === number);
    if (target && number !== current) {
      tune(number);
    } else if (!target) {
      showOsd(number, "No channel", 1500);
      setTimeout(() => showOsd(current, here ? here.name : ""), 1500);
    } else {
      showOsd(current, here ? here.name : "");
    }
  }

  function pressDigit(digit) {
    digits += digit;
    showOsd(digits.padEnd(2, "-"), "", 0);
    clearTimeout(digitTimer);
    if (digits.length >= 2) commitDigits();
    else digitTimer = setTimeout(commitDigits, 1500);
  }

  // ---------- guide ----------

  const GUIDE_KEY = "nostalgiaBox.guideHidden";

  function setGuideHidden(hidden) {
    body.classList.toggle("guide-hidden", hidden);
    localStorage.setItem(GUIDE_KEY, hidden ? "1" : "0");
  }

  setGuideHidden(localStorage.getItem(GUIDE_KEY) === "1");

  const guide = document.getElementById("guide");

  // Refresh the grid every minute without touching the video
  setInterval(async () => {
    try {
      const response = await fetch(`/guide?channel=${current}`);
      if (!response.ok) return;
      const rows = document.getElementById("guide-rows");
      const scroll = rows ? rows.scrollTop : 0;
      guide.innerHTML = await response.text();
      document.getElementById("guide-rows").scrollTop = scroll;
    } catch {
      // server restarting or similar; try again next minute
    }
  }, 60 * 1000);

  // Slowly roll through the channels like the old guide channel did
  setInterval(() => {
    const rows = document.getElementById("guide-rows");
    if (!rows || body.classList.contains("guide-hidden")) return;
    const max = rows.scrollHeight - rows.clientHeight;
    if (max <= 0) return;
    const row = rows.querySelector(".guide-row");
    const rowHeight = row ? row.offsetHeight : 50;
    rows.scrollTop = rows.scrollTop >= max ? 0 : rows.scrollTop + rowHeight;
  }, 3000);

  // ---------- keyboard (a remote will send these same keys later) ----------

  document.addEventListener("keydown", (event) => {
    if (event.ctrlKey || event.altKey || event.metaKey) return;
    if (video && video.paused && !startHint.hidden) startPlayback();

    const key = event.key;
    if (key === "ArrowUp" || key === "PageUp" || key === "+") {
      step(1);
    } else if (key === "ArrowDown" || key === "PageDown" || key === "-") {
      step(-1);
    } else if (/^[0-9]$/.test(key)) {
      pressDigit(key);
    } else if (key === "Enter" && digits) {
      commitDigits();
    } else if (key === "g" || key === "G") {
      setGuideHidden(!body.classList.contains("guide-hidden"));
    } else {
      return;
    }
    event.preventDefault();
  });
})();
