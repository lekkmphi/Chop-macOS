// Exercise the shipped engine and language model without a Windows installation.
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const test = require("node:test");
const vm = require("node:vm");

test("Vietnamese screenshot keeps its accents in offline OCR", async () => {
  const dir = path.join(__dirname, "../ui/ocr");
  const bytes = (name) => fs.readFileSync(path.join(dir, name));
  let output;
  const self = { postMessage: (text) => (output = text) };
  vm.runInNewContext(bytes("worker.js").toString(), {
    self,
    TesseractCore: require(path.join(dir, "tesseract-core-simd-lstm.js")),
  });
  await self.onmessage({
    data: {
      wasm: bytes("tesseract-core-simd-lstm.wasm"),
      model: bytes("vie.traineddata"),
      image: fs.readFileSync(path.join(__dirname, "../testdata/ocr-vi.png")),
    },
  });
  assert.equal(
    output?.trim().normalize("NFC"),
    "Dùng V để sửa từng chú thích trước khi cắt, biến đổi hoặc áp dụng hiệu ứng lên điểm ảnh.",
  );
});
