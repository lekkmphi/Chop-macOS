// Each job gets a private in-memory filesystem, discarded after recognition.
self.onmessage = async ({ data: { wasm, model, image } }) => {
  try {
    const core = await TesseractCore({
      wasmBinary: wasm,
      TesseractProgress() {},
    });
    core.FS.writeFile("vie.traineddata", new Uint8Array(model));
    core.FS.writeFile("/input", new Uint8Array(image));
    const api = new core.TessBaseAPI();
    if (api.Init(null, "vie", 1, undefined) !== 0) throw Error("Init");
    api.SetVariable("tessedit_pageseg_mode", "6");
    if (api.SetImageFile(1, 0) !== 0 || api.Recognize(null) !== 0)
      throw Error("Read");
    self.postMessage(api.GetUTF8Text());
  } catch {
    self.postMessage(null);
  }
};
