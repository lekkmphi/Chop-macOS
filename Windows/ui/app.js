"use strict";
const $ = (id) => document.getElementById(id),
  native = window.go?.main?.App;
const home = $("home"),
  editor = $("editor"),
  stage = $("stage"),
  canvas = $("image"),
  ctx = canvas.getContext("2d"),
  typing = $("typing"),
  prefs = $("prefs"),
  about = $("about"),
  panel = $("panel");
const defaults = {
  area: "Ctrl+Shift+2",
  screen: "Ctrl+Shift+1",
  ocr: "Ctrl+Alt+O",
};
let settings = {
    lang: "vi",
    close: true,
    keys: { ...defaults },
    ...JSON.parse(localStorage.getItem("chop.settings") || "{}"),
  },
  conflicts = [],
  recording = null;
const t = (vi, en) => (settings.lang === "en" ? en : vi);
const captures = {
  area: ["Scan", "Chụp vùng", "Capture area"],
  screen: ["Monitor", "Toàn màn hình", "Full screen"],
  window: ["PanelsTopLeft", "Cửa sổ đang mở", "Active window"],
  ocr: ["ScanText", "Đọc chữ / QR", "Read text / QR"],
  scroll: ["ArrowDownToLine", "Chụp cuộn", "Scrolling capture"],
  delay: ["Timer", "Hẹn giờ 5 giây", "5-second timer"],
  repeat: ["History", "Chụp lại vùng trước", "Repeat area"],
};
const tools = {
  select: ["MousePointer2", "v", "Chọn", "Select"],
  crop: ["Crop", "c", "Cắt ảnh", "Crop"],
  arrow: ["MoveUpRight", "a", "Mũi tên", "Arrow"],
  line: ["Minus", "l", "Đường thẳng", "Line"],
  pen: ["Pencil", "p", "Bút", "Pen"],
  rect: ["Square", "r", "Khung", "Rectangle"],
  oval: ["Circle", "o", "Elip", "Ellipse"],
  text: ["Type", "t", "Chữ", "Text"],
  number: ["ListOrdered", "n", "Đánh số", "Counter"],
  highlight: ["Highlighter", "h", "Đánh dấu", "Highlight"],
  blur: ["Droplet", "b", "Làm mờ", "Blur"],
  pixel: ["Grid3x3", "x", "Chia ô", "Pixelate"],
  cover: ["RectangleHorizontal", "z", "Che kín", "Redact"],
  erase: ["Eraser", "e", "Xoá", "Erase"],
  ruler: ["Ruler", "m", "Thước đo", "Ruler"],
  pick: ["Pipette", "i", "Lấy màu", "Pick color"],
  overlay: ["ImagePlus", "u", "Chèn ảnh", "Overlay"],
};
function icon(id) {
  return (
    '<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round">' +
    glyphs[id] +
    "</svg>"
  );
}
function btn(id, g, label = "", tip = "", cls = "") {
  return (
    '<button type="button" data-act="' +
    id +
    '" class="' +
    cls +
    '" title="' +
    (tip || label) +
    '" aria-label="' +
    (tip || label) +
    '">' +
    (g ? icon(g) : "") +
    (label ? "<span>" + label + "</span>" : "") +
    "</button>"
  );
}
const space = '<div class="space"></div>',
  div = "<i></i>";
let toastTimer;
function notify(text) {
  clearTimeout(toastTimer);
  $("toast").textContent = text;
  $("toast").hidden = false;
  toastTimer = setTimeout(() => ($("toast").hidden = true), 3600);
}
function error(e) {
  notify(String(e?.message || e));
}
window.addEventListener("unhandledrejection", (e) => error(e.reason));
function saveSettings() {
  localStorage.setItem("chop.settings", JSON.stringify(settings));
}
function renderHome() {
  document.documentElement.lang = settings.lang;
  const cards = Object.entries(captures).map(
    ([key, [symbol, vi, en]], i) =>
      '<button class="' +
      (i < 3 ? "tile" : "") +
      '" data-act="' +
      key +
      '">' +
      icon(symbol) +
      t(vi, en) +
      (i >= 3 ? space : "") +
      '<kbd class="' +
      (conflicts.includes(key) ? "warn" : "") +
      '">' +
      (conflicts.includes(key) ? "⚠ " : "") +
      (settings.keys[key] || "") +
      "</kbd></button>",
  );
  home.innerHTML =
    '<div class="launch"><div class="brand"><img src="icon.png" alt=""><div><h1>Chớp</h1><p>' +
    t("Chụp và chú thích ảnh trên Windows", "Capture and annotate on Windows") +
    "</p></div>" +
    space +
    btn("prefs", "Settings", t("Cài đặt", "Settings")) +
    '</div><div class="choices">' +
    cards.slice(0, 3).join("") +
    '</div><div class="smallActions">' +
    cards.slice(3).join("") +
    '</div><div class="launchFooter">' +
    btn("open", "FolderOpen", t("Mở ảnh", "Open image"), "", "primary") +
    btn("paste", "ClipboardPaste", t("Dán ảnh", "Paste image")) +
    (doc ? btn("resume", "ArrowLeft", t("Sửa tiếp", "Resume")) : "") +
    space +
    btn("about", "Info", t("Giới thiệu Chớp", "About Us")) +
    btn("quit", "Power", t("Thoát", "Quit")) +
    "</div></div>";
}
function showAbout() {
  if (about.open) return;
  const meta = (name) =>
    document.querySelector('meta[name="' + name + '"]').content;
  const version =
    t("Phiên bản", "Version") +
    " " +
    meta("version") +
    "   ·   " +
    t("Bản dựng", "Build") +
    " " +
    meta("build");
  const copyLabel = t("Chép thông tin phiên bản", "Copy version info");
  about.innerHTML = `
    <div class="brand">
      <h2 id="aboutTitle">${t("Giới thiệu Chớp", "About Us")}
        ${btn("closeabout", "X", "", t("Đóng", "Close"))}
      </h2>
      <div class="identity">
        <img src="icon.png" alt="">
        <div>
          <h3>Chớp</h3>
          <div class="release"></div>
          <div class="author"></div>
        </div>
      </div>
    </div>
    <section>
      <p>${t(
        "Chớp giúp bạn chụp, chú thích và chia sẻ ảnh màn hình ngay trên Windows.",
        "Chớp helps you capture, annotate and share screenshots right from Windows.",
      )}</p>
      <a href="https://github.com/lekkmphi/Chop-macOS" target="_blank" rel="noopener noreferrer">
        ${t("Xem trên GitHub", "View on GitHub")} <span aria-hidden="true">↗</span>
      </a>
      <h4>${icon("ShieldCheck")}${t("Quyền riêng tư", "Privacy")}</h4>
      <p>${t(
        "Chớp xử lý ảnh, nhận dạng văn bản và đọc mã QR ngay trên máy của bạn.",
        "Chớp processes images, recognizes text and reads QR codes locally on your PC.",
      )}</p>
      <footer>
        ${btn("copyversion", "Copy", copyLabel, "", "secondary")}
        ${btn("closeabout", "", t("Xong", "Done"), "", "primary")}
      </footer>
      <div role="status"></div>
    </section>`;
  about.querySelector(".release").textContent = version;
  about.querySelector(".author").textContent =
    t("Tác giả", "Author") + " · " + meta("author");
  const copy = about.querySelector('[data-act="copyversion"]');
  const github = about.querySelector("a");
  if (native) github.onclick = (event) => {
    event.preventDefault();
    window.runtime.BrowserOpenURL(github.href);
  };
  const status = about.querySelector('[role="status"]');
  let reset;
  copy.onclick = async () => {
    try {
      const text = "Chớp · Windows · " + version;
      if (native) await native.CopyText(text);
      else await navigator.clipboard.writeText(text);
      status.textContent = "";
      copy.innerHTML = icon("Check") + t("Đã chép phiên bản", "Version copied");
      clearTimeout(reset);
      reset = setTimeout(
        () => (copy.innerHTML = icon("Copy") + copyLabel),
        1200,
      );
    } catch {
      status.textContent = t(
        "Không chép được. Hãy thử lại.",
        "Could not copy. Try again.",
      );
    }
  };
  about.showModal();
}
async function register() {
  if (native) await native.AutoScroll(Boolean(settings.autoScroll));
  conflicts = native ? await native.Shortcuts(settings.keys) : [];
  renderHome();
}
function preferences() {
  prefs.innerHTML =
    "<h2>" +
    t("Cài đặt", "Settings") +
    btn("closeprefs", "X", "", t("Đóng", "Close")) +
    "</h2><label>" +
    t("Ngôn ngữ", "Language") +
    '<select id="lang"><option value="vi">Tiếng Việt</option><option value="en">English</option></select></label><label>' +
    t("Ngôn ngữ đọc chữ", "OCR language") +
    '<select id="ocrLanguage"><option value="vie">Tiếng Việt</option><option value="system">' +
    t("Theo Windows", "Windows default") +
    "</option></select></label><label>" +
    t(
      "Đóng cửa sổ sau khi sao chép ảnh",
      "Close window after copying an image",
    ) +
    '<input id="autoClose" type="checkbox"></label><label>' +
    t("Tự cuộn khi chụp trang dài", "Auto-scroll while capturing") +
    '<input id="autoScroll" type="checkbox"></label><label>' +
    t("Khởi động cùng Windows", "Start with Windows") +
    '<input id="startup" type="checkbox"></label><p>' +
    t(
      "Chọn một ô rồi nhấn Ctrl hoặc Alt cùng chữ hoặc số. Backspace để xoá. Esc để huỷ.",
      "Click a field. Use Ctrl or Alt with a letter or number. Backspace clears it. Esc cancels.",
    ) +
    "</p>" +
    Object.entries(captures)
      .map(
        ([key, [, vi, en]]) =>
          '<div class="line">' +
          t(vi, en) +
          space +
          btn(
            "record:" + key,
            null,
            recording === key
              ? t("Nhấn phím…", "Press keys…")
              : settings.keys[key] || "—",
            "",
            recording === key
              ? "active"
              : conflicts.includes(key)
                ? "warn"
                : "",
          ) +
          "</div>",
      )
      .join("") +
    (conflicts.length
      ? "<p>" +
        t(
          "Phím màu đỏ đang được dùng.",
          "Shortcuts in red are already taken.",
        ) +
        "</p>"
      : "") +
    btn(
      "reset",
      "RefreshCcw",
      t("Khôi phục phím mặc định", "Reset shortcuts"),
      "",
      "secondary",
    );
  $("lang").value = settings.lang;
  $("ocrLanguage").value = ocrLanguage();
  $("ocrLanguage").onchange = (e) => {
    settings.ocrLanguage = e.target.value;
    saveSettings();
  };
  $("lang").onchange = (e) => {
    settings.lang = e.target.value;
    saveSettings();
    renderHome();
    if (doc) toolbar();
    preferences();
  };
  $("autoClose").checked = settings.close;
  $("autoClose").onchange = (e) => {
    settings.close = e.target.checked;
    saveSettings();
  };
  $("autoScroll").checked = Boolean(settings.autoScroll);
  $("autoScroll").onchange = (e) => {
    settings.autoScroll = e.target.checked;
    saveSettings();
    native?.AutoScroll(settings.autoScroll);
  };
  const start = $("startup");
  if (native) native.Startup().then((v) => (start.checked = v));
  else start.disabled = true;
  start.onchange = async () => {
    try {
      await native.SetStartup(start.checked);
    } catch (e) {
      start.checked = !start.checked;
      alert(String(e));
    }
  };
  if (!prefs.open) prefs.showModal();
}
prefs.onclose = () => {
  recording = null;
  register();
};
function popup(title, items) {
  panel.innerHTML =
    "<h2>" +
    title +
    btn("dismiss", "X", "", t("Đóng", "Close")) +
    "</h2>" +
    items.map(([id, g, vi, en]) => btn(id, g, t(vi, en), "", "wide")).join("");
  panel.showModal();
}
function makeCanvas(w, h) {
  if (!(w >= 1 && h >= 1 && w * h <= 60000000))
    throw Error(
      t("Ảnh quá lớn hoặc không hợp lệ", "Image too large or invalid"),
    );
  const c = document.createElement("canvas");
  c.width = w;
  c.height = h;
  return c;
}
function load(src) {
  return new Promise((ok, fail) => {
    const img = new Image();
    img.onload = () => ok(img);
    img.onerror = () =>
      fail(new Error(t("Không mở được ảnh", "Unable to load image")));
    img.src = src;
  });
}
async function openLocal() {
  if (native) return native.Open();
  $("local").value = "";
  $("local").click();
}
async function pasteImage() {
  const items = await navigator.clipboard.read();
  for (const item of items) {
    let type = item.types.find((x) => x.startsWith("image/"));
    if (type) {
      const file = await item.getType(type);
      return URL.createObjectURL(file);
    }
  }
  throw Error(t("Bộ nhớ tạm chưa có ảnh", "Clipboard contains no image"));
}
let doc = null,
  historyList = [],
  redo = [],
  selected = -1,
  tool = "arrow",
  zoom = 1,
  fit = true,
  drag = null,
  typingMark = null,
  preview = null,
  pin = false,
  floating = null;
const palette = [
  "#ef334a",
  "#f78125",
  "#ffcd24",
  "#18ad75",
  "#1978ee",
  "#8059db",
  "#162330",
  "#ffffff",
];
const styles = {};
for (const key of Object.keys(tools))
  styles[key] = {
    color:
      key === "cover"
        ? palette[6]
        : key === "highlight"
          ? palette[2]
          : palette[0],
    w: 5,
    size: 36,
    font: "Segoe UI",
    bold: true,
    opacity: key === "highlight" ? 0.36 : 1,
    fill: false,
    head: 0,
  };
function mark() {
  return typingMark || doc?.marks[selected];
}
function style() {
  return mark()?.style || styles[tool];
}
function state() {
  return {
    ...doc,
    marks: doc.marks.map((m) => ({ ...m, style: { ...m.style } })),
  };
}
function historyPush() {
  historyList.push(state());
  redo = [];
  let seen = new Set(),
    n = 0;
  for (let i = historyList.length - 1; i >= 0; i--) {
    const h = historyList[i];
    for (const img of [h.base, ...h.marks.map((m) => m.image).filter(Boolean)])
      if (!seen.has(img)) {
        seen.add(img);
        n += img.width * img.height;
      }
    if (
      historyList.length - i > 30 ||
      (n > 75000000 && i < historyList.length - 1)
    ) {
      historyList.splice(0, i + 1);
      break;
    }
  }
}
function apply(next) {
  doc = next;
  selected = -1;
  preview = drag = null;
  resize(true);
  toolbar();
}
function undo(back) {
  if (typingMark) {
    finishText(true);
    return;
  }
  if (preview) {
    preview = null;
    refresh();
    return;
  }
  const a = back ? redo : historyList,
    b = back ? historyList : redo;
  if (a.length) {
    b.push(state());
    apply(a.pop());
  }
}
function flat(base) {
  historyPush();
  apply({ base, marks: [], count: doc.count });
}
async function showImage(src) {
  if (!src) return;
  const img = await load(src);
  if (img.width * img.height > 60000000) throw Error("60 MP");
  if (doc) {
    finishText();
    historyPush();
  } else {
    historyList = [];
    redo = [];
  }
  tool = "arrow";
  home.hidden = true;
  editor.hidden = false;
  apply({ base: img, marks: [], count: 1 });
  styles.text.size = Math.min(112, Math.max(30, Math.round(18 / zoom)));
}
function back() {
  finishText();
  home.hidden = false;
  editor.hidden = true;
  renderHome();
  if (pin) {
    pin = false;
    native?.Pin(false);
  }
}
function resume() {
  if (doc) {
    home.hidden = true;
    editor.hidden = false;
    resize(fit);
    toolbar();
  }
}
function resize(auto = false) {
  if (!doc || editor.hidden) return;
  const { width: w, height: h } = doc.base;
  if (canvas.width !== w || canvas.height !== h) {
    canvas.width = w;
    canvas.height = h;
  }
  fit = auto;
  if (fit)
    zoom = Math.min(
      1,
      (stage.clientWidth - 48) / w,
      (stage.clientHeight - 48) / h,
    );
  canvas.style.width = w * zoom + "px";
  canvas.style.height = h * zoom + "px";
  if (typingMark) textLayout();
  paint();
  foot();
}
window.addEventListener("resize", () => resize(fit));
function toolbar() {
  $("tools").innerHTML =
    btn("home", "ArrowLeft", "", t("Bảng điều khiển", "Control panel")) +
    btn("undo", "Undo2", "", t("Hoàn tác", "Undo") + " · Ctrl+Z") +
    btn("redo", "Redo2", "", t("Làm lại", "Redo") + " · Ctrl+Y") +
    Object.entries(tools)
      .map(
        ([id, [g, k, vi, en]]) =>
          (["select", "arrow", "text", "blur", "ruler"].includes(id)
            ? div
            : "") +
          btn(
            "tool:" + id,
            g,
            "",
            t(vi, en) + " · " + k.toUpperCase(),
            tool === id ? "active" : "",
          ),
      )
      .join("") +
    space +
    btn("copy", "Copy", t("Sao chép", "Copy"), "", "primary") +
    btn("save", "Download", t("Xuất", "Export"), "", "secondary");
  refresh();
}
function foot() {
  if (!doc) return;
  const hint = typingMark
    ? t(
        "Enter để xong · Shift + Enter xuống dòng",
        "Enter to finish · Shift + Enter for a new line",
      )
    : tool === "select"
      ? t("Kéo để di chuyển · Delete để xoá", "Drag to move · Delete to remove")
      : tool === "crop"
        ? t("Kéo chọn rồi nhấn Enter", "Drag and press Enter")
        : t("V để chọn lại chú thích", "Press V to select an annotation");
  $("foot").innerHTML =
    canvas.width +
    " × " +
    canvas.height +
    " px" +
    div +
    "<small>" +
    hint +
    "</small>" +
    space +
    btn("transform", "Layers", t("Biến đổi", "Transform")) +
    btn("read", "ScanText", "OCR / QR") +
    btn("pin", "Pin", t("Ghim", "Pin"), "", pin ? "active" : "") +
    div +
    btn("out", "Minus", "", "−") +
    Math.round(zoom * 100) +
    "%" +
    btn("in", "Plus", "", "+") +
    btn("fit", "Maximize2", "", t("Vừa khung", "Fit"));
  if (home.hidden && $("tools").childElementCount) {
    document.querySelector("[data-act=undo]").disabled =
      !historyList.length && !preview && !typingMark;
    document.querySelector("[data-act=redo]").disabled = !redo.length;
  }
}
function refresh() {
  const s = style(),
    id = mark()?.tool || tool;
  const [, k, vi, en] = tools[id];
  let html = "<strong>" + t(vi, en) + "</strong>" + div;
  if (
    !["pick", "crop", "select", "blur", "pixel", "erase", "overlay"].includes(
      id,
    )
  ) {
    html +=
      palette
        .map(
          (c) =>
            '<button class="swatch ' +
            (c === s.color ? "active" : "") +
            '" data-act="color:' +
            c +
            '" style="background:' +
            c +
            '" title="' +
            c +
            '"></button>',
        )
        .join("") +
      '<input type="color" id="color" value="' +
      s.color +
      '">' +
      div;
  }
  if (id === "text")
    html +=
      '<select id="font">' +
      ["Segoe UI", "Arial", "Georgia", "Consolas", "Trebuchet MS"]
        .map(
          (f) =>
            "<option " +
            (s.font === f ? "selected" : "") +
            ">" +
            f +
            "</option>",
        )
        .join("") +
      "</select>" +
      t(" Cỡ chữ", " Size") +
      btn("smaller", "Minus", "", "−") +
      '<input id="size" type="number" min="8" max="256" value="' +
      s.size +
      '">' +
      btn("larger", "Plus", "", "+") +
      btn("bold", "Bold", "", t("Đậm", "Bold"), s.bold ? "active" : "");
  if (
    [
      "arrow",
      "line",
      "rect",
      "oval",
      "pen",
      "number",
      "blur",
      "pixel",
      "ruler",
    ].includes(id)
  )
    html +=
      t("Độ dày", "Width") +
      '<input id="width" type="range" min="1" max="28" value="' +
      s.w +
      '">' +
      s.w +
      " px";
  if (id === "arrow")
    html +=
      div +
      ["MoveRight", "ArrowRight", "MoveHorizontal"]
        .map((g, i) =>
          btn(
            "head:" + i,
            g,
            "",
            t("Kiểu mũi tên", "Arrow style"),
            i === s.head ? "active" : "",
          ),
        )
        .join("");
  if (id === "rect" || id === "oval")
    html += btn("fill", null, t("Tô kín", "Fill"), "", s.fill ? "active" : "");
  if (id === "highlight" || id === "overlay")
    html +=
      t("Độ đậm", "Opacity") +
      '<input type="range" id="alpha" min="5" max="100" value="' +
      s.opacity * 100 +
      '">' +
      Math.round(s.opacity * 100) +
      "%";
  if (id === "select")
    html += t(
      "Bấm chọn đối tượng để sửa. Nhấp đúp để sửa chữ.",
      "Select an object to edit it. Double-click to edit text.",
    );
  if (id === "pick")
    html += t(
      "Bấm vào ảnh để sao chép mã màu HEX.",
      "Click to copy a HEX color.",
    );
  if (id === "erase")
    html += t(
      "Dùng màu cạnh trái để xoá trên nền đồng màu.",
      "Erase using the color to the left of the selection.",
    );
  html += space;
  if (typingMark || id === "crop")
    html +=
      btn("cancel", "X", "", t("Huỷ", "Cancel")) +
      btn(
        "done",
        "Check",
        id === "crop" ? t("Cắt ảnh", "Crop") : t("Xong", "Done"),
        "",
        "primary",
      );
  else if (selected >= 0)
    html +=
      btn("duplicate", "Copy", "", t("Nhân đôi", "Duplicate")) +
      btn("delete", "Trash2", "", t("Xoá", "Delete"));
  else html += "<kbd>" + k.toUpperCase() + "</kbd>";
  $("props").innerHTML = html;
  for (const [name, key] of [
    ["color", "color"],
    ["size", "size"],
    ["font", "font"],
    ["width", "w"],
    ["alpha", "opacity"],
  ]) {
    const el = $(name);
    if (!el) continue;
    el.onchange = () =>
      changeStyle(
        key,
        name === "color" || name === "font"
          ? el.value
          : name === "alpha"
            ? el.value / 100
            : Number(el.value),
      );
    if (name === "size")
      el.onkeydown = (e) => {
        if (e.key === "Enter") {
          e.preventDefault();
          el.blur();
        }
      };
  }
  canvas.style.cursor =
    tool === "select" ? "default" : tool === "text" ? "text" : "crosshair";
  foot();
  paint();
}
function changeStyle(key, value) {
  if (selected >= 0 && !typingMark) historyPush();
  const s = style();
  s[key] =
    key === "size"
      ? Math.min(256, Math.max(8, Math.round(value) || 32))
      : value;
  if (typingMark) {
    textLayout();
    typing.focus();
  }
  refresh();
}
function font(s) {
  return (s.bold ? "700 " : "400 ") + s.size + 'px "' + s.font + '",sans-serif';
}
function box(m) {
  if (m.tool === "text") {
    ctx.font = font(m.style);
    const lines = m.text.split("\n");
    return [
      m.x,
      m.y,
      Math.max(2, ...lines.map((v) => ctx.measureText(v).width)),
      m.style.size * 1.23 * lines.length,
    ];
  }
  if (m.tool === "number") {
    let r = Math.max(15, m.style.w * 4);
    return [m.x - r, m.y - r, r * 2, r * 2];
  }
  if (m.tool === "pen") {
    let xs = m.pts.map((p) => p.x),
      ys = m.pts.map((p) => p.y),
      l = Math.min(...xs),
      u = Math.min(...ys);
    return [l, u, Math.max(...xs) - l, Math.max(...ys) - u];
  }
  return [
    Math.min(m.x, m.a),
    Math.min(m.y, m.b),
    Math.abs(m.a - m.x),
    Math.abs(m.b - m.y),
  ];
}
function handles(m) {
  if (["arrow", "line", "ruler"].includes(m.tool))
    return [
      [m.x, m.y],
      [m.a, m.b],
    ];
  if (
    ["rect", "oval", "highlight", "cover", "overlay", "crop"].includes(m.tool)
  ) {
    const [x, y, w, h] = box(m);
    return [
      [x, y],
      [x + w, y],
      [x, y + h],
      [x + w, y + h],
    ];
  }
  return [];
}
function handle(m, p) {
  return handles(m).findIndex(
    ([x, y]) => Math.hypot(p.x - x, p.y - y) < 9 / zoom,
  );
}
function hit(m, p) {
  const [x, y, w, h] = box(m),
    d = 5 / zoom + m.style.w / 2;
  if (p.x < x - d || p.x > x + w + d || p.y < y - d || p.y > y + h + d)
    return false;
  if (["line", "arrow", "ruler"].includes(m.tool)) {
    const dx = m.a - m.x,
      dy = m.b - m.y;
    return (
      Math.abs((p.x - m.x) * dy - (p.y - m.y) * dx) < d * Math.hypot(dx, dy)
    );
  }
  return true;
}
function drawMark(c, m) {
  c.save();
  const s = m.style,
    [x, y, w, h] = box(m),
    r = m.tool;
  c.strokeStyle = c.fillStyle = s.color;
  c.lineWidth = s.w;
  c.lineJoin = c.lineCap = "round";
  c.beginPath();
  if (r === "pen") {
    c.moveTo(m.x, m.y);
    m.pts.forEach((p) => c.lineTo(p.x, p.y));
    c.stroke();
  }
  if (r === "rect" || r === "oval") {
    if (r === "rect") c.rect(x, y, w, h);
    else c.ellipse(x + w / 2, y + h / 2, w / 2, h / 2, 0, 0, Math.PI * 2);
    if (s.fill) c.fill();
    else c.stroke();
  }
  if (["line", "arrow", "ruler"].includes(r)) {
    const dx = m.a - m.x,
      dy = m.b - m.y,
      angle = Math.atan2(dy, dx),
      length = Math.hypot(dx, dy);
    c.moveTo(m.x, m.y);
    c.lineTo(m.a, m.b);
    c.stroke();
    if (r === "arrow") {
      function head(x, y, a) {
        c.save();
        c.translate(x, y);
        c.rotate(a);
        c.beginPath();
        const l = Math.min(5 * s.w + 5, length * 0.52);
        c.moveTo(-l, -l * 0.46);
        c.lineTo(0, 0);
        c.lineTo(-l, l * 0.46);
        if (s.head !== 1) {
          c.lineTo(-l * 0.72, 0);
          c.closePath();
          c.fill();
          c.lineWidth = 1;
        }
        c.stroke();
        c.restore();
      }
      head(m.a, m.b, angle);
      if (s.head === 2) head(m.x, m.y, angle + Math.PI);
    } else if (r === "ruler") {
      c.font = "bold " + Math.max(15, s.w * 4) + 'px "Segoe UI", sans-serif';
      c.textAlign = "center";
      c.textBaseline = "middle";
      c.strokeStyle = "#132933";
      c.fillStyle = "#fff";
      c.lineWidth = 6;
      const text = Math.round(length) + " px";
      c.strokeText(text, x + w / 2, y + h / 2);
      c.fillText(text, x + w / 2, y + h / 2);
    }
  }
  if (r === "number") {
    c.arc(m.x, m.y, w / 2, 0, Math.PI * 2);
    c.fill();
    c.strokeStyle = "white";
    c.lineWidth = 2;
    c.stroke();
    c.font = "bold " + w * 0.54 + 'px "Segoe UI", sans-serif';
    c.fillStyle = ["#ffffff", "#ffcd24"].includes(s.color)
      ? "#132933"
      : "white";
    c.textAlign = "center";
    c.textBaseline = "middle";
    c.fillText(m.num, m.x, m.y, w * 0.86);
  }
  if (r === "text") {
    c.font = font(s);
    c.textBaseline = "middle";
    m.text
      .split("\n")
      .forEach((l, i) => c.fillText(l, x, y + (i + 0.5) * s.size * 1.23));
  }
  if (r === "highlight" || r === "cover") {
    c.globalAlpha = r === "cover" ? 1 : s.opacity;
    c.fillRect(
      Math.floor(x),
      Math.floor(y),
      Math.ceil(x + w) - Math.floor(x),
      Math.ceil(y + h) - Math.floor(y),
    );
  }
  if (r === "overlay" && m.image) {
    c.globalAlpha = s.opacity;
    c.drawImage(m.image, x, y, w, h);
  }
  if (w && h && ["blur", "pixel", "erase"].includes(r)) {
    if (r === "erase") {
      const [red, green, blue] = c.getImageData(
        Math.max(0, x - 1),
        y + h / 2,
        1,
        1,
      ).data;
      c.fillStyle = "rgb(" + [red, green, blue] + ")";
      c.fillRect(x, y, w, h);
    } else {
      const factor = r === "pixel" ? s.w * 4 : 1;
      const layer = makeCanvas(
        Math.max(1, Math.floor(w / factor)),
        Math.max(1, Math.floor(h / factor)),
      );
      layer
        .getContext("2d")
        .drawImage(c.canvas, x, y, w, h, 0, 0, layer.width, layer.height);
      c.rect(x, y, w, h);
      c.clip();
      c.imageSmoothingEnabled = false;
      if (r === "blur") c.filter = "blur(" + s.w * 2 + "px)";
      c.drawImage(layer, x, y, w, h);
    }
  }
  c.restore();
}
function outline(m) {
  const [x, y, w, h] = box(m);
  ctx.save();
  if (m.tool === "crop") {
    ctx.fillStyle = "#05162688";
    ctx.beginPath();
    ctx.rect(0, 0, canvas.width, canvas.height);
    ctx.rect(x, y, w, h);
    ctx.fill("evenodd");
    ctx.strokeStyle = "#fff9";
    ctx.lineWidth = 1 / zoom;
    ctx.beginPath();
    for (const i of [1, 2]) {
      ctx.moveTo(x, y + (h * i) / 3);
      ctx.lineTo(x + w, y + (h * i) / 3);
      ctx.moveTo(x + (w * i) / 3, y);
      ctx.lineTo(x + (w * i) / 3, y + h);
    }
    ctx.stroke();
  }
  ctx.lineWidth = 2.5 / zoom;
  ctx.strokeStyle = "#fff";
  ctx.strokeRect(x, y, w, h);
  ctx.lineWidth = 1.25 / zoom;
  ctx.strokeStyle = "#008d85";
  ctx.strokeRect(x, y, w, h);
  ctx.fillStyle = "#fff";
  for (const [px, py] of handles(m)) {
    ctx.beginPath();
    ctx.arc(px, py, 4 / zoom, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();
  }
  ctx.restore();
}
function compose(c, editing = false) {
  c.clearRect(0, 0, c.canvas.width, c.canvas.height);
  c.drawImage(doc.base, 0, 0);
  doc.marks.forEach((m, i) => {
    if (!editing || i !== selected || !typingMark) drawMark(c, m);
  });
}
function paint() {
  if (!doc) return;
  compose(ctx, true);
  if (preview) {
    if (["crop", "blur", "pixel", "erase"].includes(preview.tool))
      outline(preview);
    else drawMark(ctx, preview);
  }
  if (selected >= 0 && !typingMark) outline(doc.marks[selected]);
}
function output() {
  finishText();
  const out = makeCanvas(canvas.width, canvas.height);
  compose(out.getContext("2d"));
  if (preview?.tool === "crop") {
    const [x, y, w, h] = box(preview);
    if (w && h) {
      const crop = makeCanvas(w, h);
      crop.getContext("2d").drawImage(out, -x, -y);
      return crop;
    }
  }
  return out;
}
function textLayout() {
  const m = typingMark,
    s = m.style;
  m.text = typing.value;
  const [, , w, h] = box(m);
  Object.assign(typing.style, {
    font: font({ ...s, size: s.size * zoom }),
    lineHeight: s.size * zoom * 1.23 + "px",
    color: s.color,
    width: Math.min(canvas.width, Math.max(s.size * 2, w + 8)) * zoom + "px",
    height: (h + 3) * zoom + "px",
    left: Math.max(0, Math.min(m.x, canvas.width - w - 6)) * zoom + "px",
    top: Math.max(0, Math.min(m.y, canvas.height - h)) * zoom + "px",
  });
}
function beginText(p, i = -1) {
  selected = i;
  typingMark =
    i < 0
      ? {
          tool: "text",
          style: { ...styles.text },
          x: p.x,
          y: Math.max(0, p.y - styles.text.size * 0.55),
          text: "",
        }
      : structuredClone(doc.marks[i]);
  typing.hidden = false;
  typing.value = typingMark.text;
  textLayout();
  refresh();
  typing.focus();
  typing.setSelectionRange(typing.value.length, typing.value.length);
}
function finishText(cancel = false) {
  if (!typingMark) return;
  const m = typingMark;
  m.x = parseFloat(typing.style.left) / zoom;
  m.y = parseFloat(typing.style.top) / zoom;
  typingMark = null;
  typing.hidden = true;
  if (!cancel && (m.text.trim() || selected >= 0)) {
    historyPush();
    if (!m.text.trim()) doc.marks.splice(selected, 1);
    else if (selected >= 0) doc.marks[selected] = m;
    else doc.marks.push(m);
    styles.text = { ...m.style };
  }
  selected = -1;
  refresh();
}
typing.oninput = textLayout;
typing.onkeydown = (e) => {
  if (e.isComposing) return;
  if (e.key === "Escape" || (e.key === "Enter" && !e.shiftKey)) {
    e.preventDefault();
    finishText(e.key === "Escape");
  }
  if (e.ctrlKey && e.key.toLowerCase() === "b") {
    e.preventDefault();
    changeStyle("bold", !style().bold);
  }
  e.stopPropagation();
};
async function choose(id, img) {
  finishText();
  if (id === "overlay" && !img) {
    const src = await openLocal();
    if (!src) return;
    img = await load(src);
  }
  floating = img;
  selected = -1;
  preview = drag = null;
  tool = id;
  toolbar();
}
function pos(e) {
  const r = canvas.getBoundingClientRect();
  return {
    x: Math.round(
      Math.min(canvas.width, Math.max(0, (e.clientX - r.left) / zoom)),
    ),
    y: Math.round(
      Math.min(canvas.height, Math.max(0, (e.clientY - r.top) / zoom)),
    ),
  };
}
function shifted(m, dx, dy) {
  const pts = m.pts?.map((p) => ({ x: p.x + dx, y: p.y + dy }));
  return { ...m, x: m.x + dx, y: m.y + dy, a: m.a + dx, b: m.b + dy, pts };
}
function adjust(m, handleId, p) {
  const h = handles(m);
  if (h.length === 2)
    return handleId ? { ...m, a: p.x, b: p.y } : { ...m, x: p.x, y: p.y };
  const [x, y] = h[3 - handleId];
  return { ...m, x, y, a: p.x, b: p.y };
}
let pan = false;
canvas.onpointerdown = (e) => {
  e.preventDefault();
  if (typingMark) {
    finishText();
    return;
  }
  if (document.activeElement instanceof HTMLElement)
    document.activeElement.blur();
  const p = pos(e);
  canvas.setPointerCapture(e.pointerId);
  if (e.button === 2 || pan) {
    drag = {
      pan: true,
      x: e.clientX,
      y: e.clientY,
      sx: stage.scrollLeft,
      sy: stage.scrollTop,
    };
    return;
  }
  if (tool === "select") {
    const grip = selected < 0 ? -1 : handle(mark(), p);
    if (grip < 0) selected = doc.marks.findLastIndex((m) => hit(m, p));
    if (selected >= 0) {
      if (e.detail === 2 && mark().tool === "text") {
        beginText(p, selected);
        return;
      }
      drag = { start: p, old: mark(), grip };
    }
    refresh();
    return;
  }
  if (tool === "pick") {
    const rgb = Array.from(
      ctx
        .getImageData(
          Math.min(canvas.width - 1, p.x),
          Math.min(canvas.height - 1, p.y),
          1,
          1,
        )
        .data.slice(0, 3),
    );
    const color =
      "#" + rgb.map((n) => n.toString(16).padStart(2, "0")).join("");
    Object.values(styles).forEach((s) => (s.color = color));
    copyText(color);
    return;
  }
  if (tool === "text") {
    beginText(
      p,
      doc.marks.findLastIndex((m) => m.tool === "text" && hit(m, p)),
    );
    return;
  }
  if (tool === "crop" && preview) {
    const grip = handle(preview, p);
    if (grip >= 0 || hit(preview, p)) {
      drag = { start: p, old: preview, grip };
      return;
    }
  }
  preview = {
    tool,
    x: p.x,
    y: p.y,
    a: p.x,
    b: p.y,
    style: { ...styles[tool] },
    pts: [p],
    image: floating,
  };
  if (tool === "number") {
    historyPush();
    preview.num = doc.count++;
    doc.marks.push(preview);
    preview = null;
    refresh();
    return;
  }
  drag = { start: p };
};
canvas.ondblclick = (e) => {
  if (tool === "select" && mark()?.tool === "text") beginText(pos(e), selected);
  else if (tool === "crop" && preview) cropNow();
};
canvas.oncontextmenu = (e) => e.preventDefault();
canvas.onpointermove = (e) => {
  if (!drag) return;
  if (drag.pan) {
    stage.scrollLeft = drag.sx + drag.x - e.clientX;
    stage.scrollTop = drag.sy + drag.y - e.clientY;
    return;
  }
  const p = pos(e),
    dx = p.x - drag.start.x,
    dy = p.y - drag.start.y;
  if (drag.old) {
    if (!drag.moved && selected >= 0) historyPush();
    drag.moved = true;
    const m = drag.old,
      [x, y, w, h] = box(m);
    const next =
      drag.grip < 0
        ? shifted(
            m,
            Math.min(canvas.width - x - w, Math.max(-x, dx)),
            Math.min(canvas.height - y - h, Math.max(-y, dy)),
          )
        : adjust(m, drag.grip, p);
    if (selected >= 0) doc.marks[selected] = next;
    else preview = next;
  } else if (preview) {
    const m = preview;
    m.a = p.x;
    m.b = p.y;
    if (tool === "pen") m.pts.push(p);
    if (e.shiftKey && ["line", "arrow", "ruler"].includes(tool)) {
      if (Math.abs(dx) > Math.abs(dy)) m.b = m.y;
      else m.a = m.x;
    }
    if (e.shiftKey && ["rect", "oval", "overlay"].includes(tool)) {
      const ratio = floating ? floating.width / floating.height : 1,
        h = Math.min(Math.abs(dx) / ratio, Math.abs(dy));
      m.a = m.x + Math.sign(dx) * h * ratio;
      m.b = m.y + Math.sign(dy) * h;
    }
  }
  paint();
};
canvas.onpointerup = (e) => {
  if (!drag) return;
  if (!drag.pan && !drag.old) canvas.onpointermove(e);
  drag = null;
  if (preview) {
    const [, , w, h] = box(preview);
    if (
      (!w && !h) ||
      ((!w || !h) && !["arrow", "line", "pen", "ruler"].includes(tool))
    )
      preview = null;
    else if (tool !== "crop") {
      if (["blur", "pixel", "erase"].includes(tool)) {
        const result = output();
        drawMark(result.getContext("2d"), preview);
        flat(result);
        return;
      }
      historyPush();
      doc.marks.push(preview);
      preview = null;
    }
  }
  refresh();
};
canvas.onpointercancel = () => {
  drag = null;
  preview = null;
  paint();
};
function cropNow() {
  if (preview?.tool === "crop") {
    const result = output();
    preview = null;
    flat(result);
  }
}
async function copyText(value) {
  if (native) await native.CopyText(value);
  else await navigator.clipboard.writeText(value);
  notify(t("Đã sao chép", "Copied"));
}
function ocrLanguage() {
  return settings.ocrLanguage || (settings.lang === "en" ? "system" : "vie");
}
let reading = false;
async function recognize(data, background = false) {
  const report = background ? (message) => native.OCRNotice(message) : notify;
  if (reading) return;
  reading = true;
  try {
    if (!background) notify(t("Đang đọc chữ và mã QR…", "Reading text and QR code…"));
    const system = ocrLanguage() === "system";
    if (system && !native) return notify("Windows OCR");
    let copied = native && (await native.ReadAndCopy(data, system));
    if (!copied && !system) {
      const text = await readVietnamese(data);
      if (text) {
        if (!native) return await copyText(text);
        copied = await native.CopyOCRText(text);
      }
    }
    await report(
      copied
        ? t("Đã sao chép", "Copied")
        : t("Không tìm thấy chữ hoặc mã QR", "No text or QR code found"),
    );
  } catch (e) {
    if (background)
      await report(t("Không thể đọc hoặc chép chữ", "Could not read or copy text"));
    else error(e);
  } finally {
    reading = false;
  }
}
async function exportImage(ext) {
  const result = output();
  if (native) {
    if (await native.Save(result.toDataURL(), ext))
      notify(t("Đã lưu ảnh", "Saved"));
  } else {
    const a = document.createElement("a");
    a.href = result.toDataURL(ext === "jpg" ? "image/jpeg" : "image/png");
    a.download = "Chop." + ext;
    a.click();
  }
}
function removeMark() {
  if (selected < 0) return;
  historyPush();
  doc.marks.splice(selected, 1);
  selected = -1;
  refresh();
}
function changeZoom(value) {
  zoom = Math.min(12, Math.max(0.01, value));
  resize(false);
}
async function transform(id) {
  const src = output(),
    w = src.width,
    h = src.height;
  let out, c;
  if (id === "resize") {
    const width = Number($("newWidth").value);
    if (!Number.isInteger(width) || width <= 0)
      throw Error(t("Chiều rộng không hợp lệ", "Invalid width"));
    out = makeCanvas(width, Math.max(1, Math.round((h * width) / w)));
    c = out.getContext("2d");
    c.imageSmoothingQuality = "high";
    c.drawImage(src, 0, 0, out.width, out.height);
  } else if (id === "rotate") {
    out = makeCanvas(h, w);
    c = out.getContext("2d");
    c.translate(h, 0);
    c.rotate(Math.PI / 2);
    c.drawImage(src, 0, 0);
  } else if (id === "background") {
    const pad = Math.max(24, Math.round(w * 0.065));
    out = makeCanvas(w + pad * 2, h + pad * 2);
    c = out.getContext("2d");
    const grad = c.createLinearGradient(0, 0, out.width, out.height);
    grad.addColorStop(0, "#093b50");
    grad.addColorStop(1, "#7ce0bb");
    c.fillStyle = grad;
    c.fillRect(0, 0, out.width, out.height);
    c.fillStyle = "#fff";
    c.shadowColor = "#10242c66";
    c.shadowBlur = pad * 0.5;
    c.shadowOffsetY = pad * 0.15;
    c.beginPath();
    c.roundRect(pad, pad, w, h, pad * 0.24);
    c.fill();
    c.shadowColor = "transparent";
    c.clip();
    c.drawImage(src, pad, pad);
  } else {
    const url = await openLocal();
    if (!url) return;
    const other = await load(url),
      v = id === "vertical";
    out = makeCanvas(
      v ? Math.max(w, other.width) : w + other.width,
      v ? h + other.height : Math.max(h, other.height),
    );
    c = out.getContext("2d");
    c.fillStyle = "white";
    c.fillRect(0, 0, out.width, out.height);
    c.drawImage(src, 0, 0);
    c.drawImage(other, v ? 0 : w, v ? h : 0);
  }
  flat(out);
}
async function act(id) {
  if (id === "about") return showAbout();
  if (id === "closeabout") return about.close();
  if (id === "copyversion") return;
  if (id.startsWith("record:")) {
    await native?.Shortcuts({});
    recording = id.slice(7);
    preferences();
    return;
  }
  if (id.startsWith("tool:")) return choose(id.slice(5));
  if (id.startsWith("color:")) return changeStyle("color", id.slice(6));
  if (id.startsWith("head:")) return changeStyle("head", Number(id.slice(5)));
  if (Object.hasOwn(captures, id)) {
    if (
      id === "scroll" &&
      !confirm(
        settings.autoScroll
          ? t(
              "Chọn vùng cần tự cuộn. Nhấn Esc để dừng.",
              "Select a region to auto-scroll. Press Esc to stop.",
            )
          : t(
              "Chọn vùng rồi cuộn chậm xuống. Nhấn Esc để dừng và ghép ảnh.",
              "Select an area and scroll down slowly. Press Esc to finish.",
            ),
      )
    )
      return;
    if (native) return native.Capture(id);
    return notify("Windows");
  }
  if (panel.open) panel.close();
  switch (id) {
    case "quit":
      if (
        !doc ||
        confirm(
          t(
            "Thoát Chớp? Ảnh chưa lưu sẽ mất.",
            "Quit Chớp? Unsaved edits will be lost.",
          ),
        )
      )
        await native?.Quit();
      break;
    case "prefs":
      preferences();
      break;
    case "closeprefs":
      prefs.close();
      break;
    case "reset":
      recording = null;
      settings.keys = { ...defaults };
      saveSettings();
      await register();
      preferences();
      break;
    case "home":
      back();
      break;
    case "resume":
      resume();
      break;
    case "open":
      await showImage(await openLocal());
      break;
    case "paste":
      await showImage(await pasteImage());
      break;
    case "undo":
      undo(false);
      break;
    case "redo":
      undo(true);
      break;
    case "delete":
      removeMark();
      break;
    case "duplicate":
      if (selected >= 0) {
        historyPush();
        const m = mark();
        doc.marks.push({ ...shifted(m, 12, 12), style: { ...m.style } });
        selected = doc.marks.length - 1;
        refresh();
      }
      break;
    case "bold":
      changeStyle("bold", !style().bold);
      break;
    case "fill":
      changeStyle("fill", !style().fill);
      break;
    case "smaller":
      changeStyle("size", style().size - 1);
      break;
    case "larger":
      changeStyle("size", style().size + 1);
      break;
    case "cancel":
      if (typingMark) finishText(true);
      else {
        preview = null;
        selected = -1;
        drag = null;
        refresh();
      }
      break;
    case "done":
      if (typingMark) finishText();
      else cropNow();
      break;
    case "in":
      changeZoom(zoom * 1.25);
      break;
    case "out":
      changeZoom(zoom * 0.8);
      break;
    case "fit":
      resize(true);
      break;
    case "pin":
      pin = !pin;
      await native?.Pin(pin);
      foot();
      break;
    case "read":
      await recognize(output().toDataURL());
      break;
    case "copy": {
      const img = output();
      if (native) await native.Copy(img.toDataURL());
      else
        await navigator.clipboard.write([
          new ClipboardItem({
            "image/png": await new Promise((ok) => img.toBlob(ok)),
          }),
        ]);
      if (settings.close) {
        back();
        await native?.Hide();
      } else notify(t("Đã sao chép ảnh", "Image copied"));
      break;
    }
    case "save":
      popup(t("Xuất ảnh", "Export image"), [
        ["png", "FileImage", "PNG", "PNG"],
        ["jpg", "FileImage", "JPEG", "JPEG"],
        ["pdf", "FileImage", "PDF", "PDF"],
      ]);
      break;
    case "png":
    case "jpg":
    case "pdf":
      await exportImage(id);
      break;
    case "transform":
      popup(t("Biến đổi", "Transform"), [
        ["resizeForm", "Scaling", "Đổi kích thước", "Resize"],
        ["rotate", "RotateCw", "Xoay 90°", "Rotate 90°"],
        ["background", "Palette", "Thêm nền", "Add background"],
        ["vertical", "Layers", "Ghép dọc", "Stack vertically"],
        ["horizontal", "Combine", "Ghép ngang", "Join horizontally"],
      ]);
      break;
    case "resizeForm":
      panel.innerHTML =
        "<h2>" +
        t("Đổi kích thước", "Resize") +
        btn("dismiss", "X", "", "Close") +
        "</h2><label>" +
        t("Chiều rộng mới (px)", "New width (px)") +
        '<input id="newWidth" type="number" min="1" value="' +
        canvas.width +
        '"></label>' +
        btn("resize", "Check", t("Áp dụng", "Apply"), "", "primary");
      panel.showModal();
      break;
    case "resize":
    case "rotate":
    case "background":
    case "vertical":
    case "horizontal":
      await transform(id);
      break;
  }
}
document.addEventListener("click", (e) => {
  const b = e.target.closest("button");
  if (b?.dataset.act) act(b.dataset.act).catch(error);
});
document.addEventListener("keydown", async (e) => {
  if (about.open) return;
  if (recording) {
    e.preventDefault();
    if (["Shift", "Control", "Alt", "Meta"].includes(e.key)) return;
    if (e.key === "Backspace" || e.key === "Delete")
      delete settings.keys[recording];
    else if (e.key !== "Escape") {
      const key = e.code.replace(/^(Key|Digit)/, "");
      if (!(e.ctrlKey || e.altKey) || !/^[A-Z0-9]$/.test(key)) return;
      const combination = [
        e.ctrlKey ? "Ctrl" : "",
        e.altKey ? "Alt" : "",
        e.shiftKey ? "Shift" : "",
        key,
      ]
        .filter(Boolean)
        .join("+");
      if (
        Object.entries(settings.keys).some(
          ([k, v]) => k !== recording && v === combination,
        )
      ) {
        alert(t("Trùng phím tắt", "Duplicate shortcut"));
        return;
      }
      settings.keys[recording] = combination;
    }
    recording = null;
    saveSettings();
    await register();
    preferences();
    return;
  }
  if (prefs.open || panel.open || e.target.matches("input,textarea,select"))
    return;
  const k = e.key.toLowerCase();
  if (e.ctrlKey) {
    const action = {
      s: "png",
      c: "copy",
      z: e.shiftKey ? "redo" : "undo",
      y: "redo",
      d: "duplicate",
      "+": "in",
      "=": "in",
      "-": "out",
      0: "fit",
      o: "open",
      ",": "prefs",
    }[k];
    if (action && (!editor.hidden || ["open", "prefs"].includes(action))) {
      e.preventDefault();
      act(action).catch(error);
    }
    return;
  }
  if (editor.hidden) return;
  if (k === " ") {
    e.preventDefault();
    pan = true;
    return;
  }
  if (k === "escape") act("cancel");
  if (k === "enter") act("done");
  if (k === "delete" || k === "backspace") act("delete");
  if (selected >= 0 && k.startsWith("arrow")) {
    e.preventDefault();
    historyPush();
    const d = e.shiftKey ? 10 : 1;
    doc.marks[selected] = shifted(
      mark(),
      k === "arrowleft" ? -d : k === "arrowright" ? d : 0,
      k === "arrowup" ? -d : k === "arrowdown" ? d : 0,
    );
    refresh();
    return;
  }
  const id = Object.keys(tools).find((key) => tools[key][1] === k);
  if (id) await choose(id);
});
document.addEventListener("keyup", (e) => {
  if (e.key === " ") pan = false;
});
window.addEventListener("blur", () => (pan = false));
document.addEventListener("paste", async (e) => {
  if (
    e.target.matches("input,textarea") ||
    prefs.open ||
    panel.open ||
    about.open
  )
    return;
  const file = e.clipboardData.files[0];
  if (!file) return;
  e.preventDefault();
  const src = URL.createObjectURL(file);
  try {
    if (editor.hidden) await showImage(src);
    else await choose("overlay", await load(src));
  } finally {
    URL.revokeObjectURL(src);
  }
});
$("local").onchange = async (e) => {
  const f = e.target.files[0];
  if (f) await showImage(URL.createObjectURL(f));
};
if (native) {
  window.runtime.EventsOn("about", showAbout);
  window.runtime.EventsOn("capture", async ({ mode, data }) => {
    if (mode === "ocr") return recognize(data, true);
    if (about.open) about.close();
    if (prefs.open) prefs.close();
    if (panel.open) panel.close();
    await showImage(data);
  });
  window.runtime.EventsOn("ocrProblem", () =>
    native.OCRNotice(t("Không thể chụp vùng đã chọn", "Could not capture selection")),
  );
  window.runtime.EventsOn("problem", notify);
}
renderHome();
register();
