// Parallel compressed chunks keep slow connections from blocking the entire game download.
(() => {
  if (!window.DecompressionStream) return;
  const original = window.fetch.bind(window);
  const parts = /*PARTS*/;
  const read = async name => {
    const response = await original(name);
    if (!response.ok) throw new Error(name);
    return new Uint8Array(await new Response(response.body.pipeThrough(new DecompressionStream('gzip'))).arrayBuffer());
  };
  window.fetch = async (url, options) => {
    if (typeof url !== 'string' || !url.endsWith('game.wasm')) return original(url, options);
    try {
      const chunks = await Promise.all(parts.map(read));
      return new Response(new Blob(chunks, {type:'application/wasm'}));
    } catch {
      return original(url, options);
    }
  };
})();
