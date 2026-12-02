"use strict";
// Keep the verified RC9 links if RC10 is not publicly published with both files.
(async function () {
  const tag = "v0.2.0-rc10";
  const base = "https://github.com/Camilo082/ColombWar/releases/download/" + tag + "/";
  const windows = "ColombWar-" + tag + "-Windows-x64.zip";
  const android = "ColombWar-" + tag + "-Android.apk";
  try {
    const response = await fetch("https://api.github.com/repos/Camilo082/ColombWar/releases/tags/" + tag);
    if (!response.ok) return;
    const release = await response.json();
    if (release.draft || !release.published_at || release.tag_name !== tag || !Array.isArray(release.assets)) return;
    const win = release.assets.find(a => a.name === windows && a.state === "uploaded" && a.size > 0 && a.browser_download_url === base + windows);
    const apk = release.assets.find(a => a.name === android && a.state === "uploaded" && a.size > 0 && a.browser_download_url === base + android);
    const manifest = release.assets.find(a => a.name === "SHA256SUMS.txt" && a.state === "uploaded");
    if (!win || !apk || !manifest) return;
    const put = (id, value) => { document.getElementById(id).textContent = value; };
    document.getElementById("windows-download").href = win.browser_download_url;
    document.getElementById("android-download").href = apk.browser_download_url;
    document.getElementById("release-notes").href = "https://github.com/Camilo082/ColombWar/releases/tag/" + tag;
    put("hero-version", "Edición feria · " + tag);
    put("download-version", "Versión actual · " + tag);
    put("windows-spec", "ZIP · " + Math.round(win.size / 1048576) + " MiB · 64 bits");
    put("android-spec", "APK firmado · " + Math.round(apk.size / 1048576) + " MiB · ARM64");
    put("android-instructions", "Instala el APK. Personaliza tamaño, posición, visibilidad y opacidad de los controles en Opciones → Controles. Si Android lo solicita, autoriza la instalación desde la aplicación que abrió el archivo.");
    put("online-instructions", "Juega por Internet: todos deben usar RC10. Abre Partida por Internet, escribe la contraseña y pulsa Conectar a ColombWar. El anfitrión debe mantener abierta su sala y Playit. Si no hay conexión, usa el modo local o LAN.");
  } catch (_) {
    // Network or API rate limits: the static RC9 links remain usable.
  }
})();
