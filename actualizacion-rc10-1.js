"use strict";
(async function () {
  const tag = "v0.2.0-rc10.1";
  const prefix = "https://github.com/Camilo082/ColombWar/releases/download/" + tag + "/";
  const winName = "ColombWar-" + tag + "-Windows-x64.zip";
  const apkName = "ColombWar-" + tag + "-Android.apk";
  try {
    const response = await fetch("https://api.github.com/repos/Camilo082/ColombWar/releases/tags/" + tag);
    if (!response.ok) return;
    const release = await response.json();
    if (release.draft || !release.published_at || release.tag_name !== tag || !Array.isArray(release.assets)) return;
    const win = release.assets.find(a => a.name === winName && a.state === "uploaded" && a.size > 0 && a.browser_download_url === prefix + winName);
    const apk = release.assets.find(a => a.name === apkName && a.state === "uploaded" && a.size > 0 && a.browser_download_url === prefix + apkName);
    if (!win) return;
    const button = document.getElementById("windows-download");
    button.dataset.updated = "true";
    button.href = win.browser_download_url;
    document.getElementById("release-notes").href = "https://github.com/Camilo082/ColombWar/releases/tag/" + tag;
    document.getElementById("windows-spec").textContent = "ZIP · " + Math.round(win.size / 1048576) + " MiB · 64 bits";
    if (!apk || !release.assets.some(a => a.name === "SHA256SUMS.txt" && a.state === "uploaded")) return;
    document.getElementById("android-download").dataset.updated = "true";
    document.getElementById("android-download").href = apk.browser_download_url;
    document.getElementById("android-spec").textContent = "APK firmado · " + Math.round(apk.size / 1048576) + " MiB · ARM64";
    document.getElementById("android-instructions").textContent = "Disparo y salto más grandes, esquiva y deslizamiento a la izquierda, recarga y definitiva visibles. Si ya tienes el juego, instala la actualización sin desinstalar. Para volver al nuevo diseño, usa Opciones → Controles → Personalizar controles táctiles → Usar diseño nuevo.";
  } catch (_) {
    // Keep the working RC10 downloads if release lookup is unavailable.
  }
})();
