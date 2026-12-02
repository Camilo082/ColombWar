const viewer = document.querySelector("#visor");
if (typeof viewer?.showModal === "function") {
  const photo = viewer.querySelector("img");
  const caption = viewer.querySelector("#leyenda-visor");
  let opener;
  document.querySelectorAll(".gallery figure").forEach((figure) => {
    const link = figure.querySelector("a");
    link.addEventListener("click", (event) => {
      if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
      event.preventDefault();
      opener = link;
      photo.src = link.href;
      photo.alt = link.querySelector("img").alt;
      caption.textContent = figure.querySelector("figcaption").textContent;
      viewer.showModal();
    });
  });
  viewer.addEventListener("close", () => opener?.focus());
}
