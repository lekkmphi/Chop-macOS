"use strict";

// Load from the app's embedded filesystem. A self-contained worker avoids
// WebView2 forwarding worker subrequests to the network.
async function readVietnamese(data) {
  async function asset(file) {
    const response = await fetch("./ocr/" + file);
    if (!response.ok) throw new Error("OCR: " + file);
    return response.arrayBuffer();
  }
  const [bootstrap, script, wasm, model, image] = await Promise.all([
    asset("tesseract-core-simd-lstm.js"),
    asset("worker.js"),
    asset("tesseract-core-simd-lstm.wasm"),
    asset("vie.traineddata"),
    prepareTextImage(data),
  ]);
  const url = URL.createObjectURL(
    new Blob([bootstrap, "\n", script], { type: "text/javascript" }),
  );
  let worker;
  let timeout;
  try {
    worker = new Worker(url);
    const result = await new Promise((resolve, reject) => {
      const fail = () =>
        reject(
          new Error(
            t(
              "Không đọc được tiếng Việt. Hãy thử chọn vùng nhỏ hơn.",
              "Vietnamese OCR failed. Try a smaller area.",
            ),
          ),
        );
      worker.onerror = fail;
      worker.onmessage = ({ data }) =>
        typeof data === "string" ? resolve(data) : fail();
      timeout = setTimeout(fail, 45000);
      worker.postMessage({ wasm, model, image }, [wasm, model, image]);
    });
    return result.trim().normalize("NFC");
  } finally {
    clearTimeout(timeout);
    worker?.terminate();
    URL.revokeObjectURL(url);
  }
}

async function prepareTextImage(data) {
  const img = await load(data);
  // Scale small screen text for the recognizer. Bound memory for long captures.
  const scale = Math.min(
    1.5,
    Math.sqrt(14000000 / (img.width * img.height)),
    32000 / Math.max(img.width, img.height),
  );
  const width = Math.max(1, Math.round(img.width * scale));
  const height = Math.max(1, Math.round(img.height * scale));
  const canvas = makeCanvas(width + 24, height + 24);
  const ctx = canvas.getContext("2d");
  ctx.fillStyle = "white";
  ctx.fillRect(0, 0, canvas.width, canvas.height);
  ctx.imageSmoothingQuality = "high";
  ctx.drawImage(img, 12, 12, width, height);
  const pixels = ctx.getImageData(12, 12, width, height);
  const rgba = pixels.data;
  let dark = 0;
  for (let i = 0; i < rgba.length; i += 4) {
    const gray = (rgba[i] * 77 + rgba[i + 1] * 150 + rgba[i + 2] * 29) >> 8;
    rgba[i] = gray;
    if (gray < 128) dark++;
  }
  const invert = dark > (width * height) / 2;
  for (let i = 0; i < rgba.length; i += 4) {
    rgba[i] = rgba[i + 1] = rgba[i + 2] = invert ? 255 - rgba[i] : rgba[i];
  }
  ctx.putImageData(pixels, 12, 12);
  const png = await new Promise((resolve) =>
    canvas.toBlob(resolve, "image/png"),
  );
  return png.arrayBuffer();
}
