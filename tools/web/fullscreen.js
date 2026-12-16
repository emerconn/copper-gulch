// iPhone Safari needs a real page scroll to collapse its toolbar. Keep the
// canvas fixed and let Safari handle the swipe outside Godot's touch surface.
const landscape = window.matchMedia("(orientation: landscape)");
const promptLayer = document.createElement("div");
promptLayer.id = "toolbar-prompt";
promptLayer.innerHTML = `
  <strong>Swipe up to hide Safari’s toolbar</strong>
  <span>If it stays visible, use Page Menu → Hide Toolbar.</span>
  <button type="button">Continue</button>
`;

window.gulchFullscreen = {
  get active() {
    return document.body.classList.contains("expanded");
  },
  enter() {
    if (!landscape.matches || this.active) return;
    document.body.classList.add("expanded");
    document.body.append(promptLayer);
  },
  exit() {
    promptLayer.remove();
    window.scrollTo(0, 0);
    document.body.classList.remove("expanded");
  }
};

promptLayer.querySelector("button").onclick = () => promptLayer.remove();
window.addEventListener("scroll", () => {
  if (window.scrollY > 60) promptLayer.remove();
});
landscape.addEventListener("change", () => {
  if (!landscape.matches && window.gulchFullscreen.active) window.gulchFullscreen.exit();
});
