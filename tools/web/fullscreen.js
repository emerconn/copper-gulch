// iPhone Safari needs a real page scroll to collapse its toolbar. Keep the
// canvas fixed and let Safari handle the swipe outside Godot's touch surface.
const landscape = window.matchMedia("(orientation: landscape)");
// The large viewport is the space available with Safari's toolbar collapsed.
// Measure it independently of the scroll position and the current Godot scene.
const fullHeight = document.createElement("div");
fullHeight.style.cssText = "position:fixed; visibility:hidden; height:100vh; height:100lvh";
document.body.append(fullHeight);

const promptLayer = document.createElement("div");
promptLayer.id = "toolbar-prompt";
promptLayer.innerHTML = `
  <svg aria-hidden="true" width="44" height="44" viewBox="0 0 44 44">
    <path d="M8 22 22 8 36 22 M8 36 22 22 36 36" fill="none" stroke="currentColor" stroke-width="5"/>
  </svg>
  <strong>Swipe up to hide Safari’s toolbar</strong>
  <span>If it stays visible, use Page Menu → Hide Toolbar.</span>
`;

window.gulchFullscreen = {
  active: false,
  enter() {
    if (!landscape.matches || this.active) return;
    document.body.classList.add("expanded");
    document.body.append(promptLayer);
  }
};

function syncFullscreen() {
  const visible = window.visualViewport?.height ?? window.innerHeight;
  // Allow for rounding between fractional CSS pixels and offsetHeight.
  const active = landscape.matches && visible >= fullHeight.offsetHeight - 2;
  window.gulchFullscreen.active = active;
  if (active || !landscape.matches) promptLayer.remove();
  if (!landscape.matches && document.body.classList.contains("expanded")) {
    document.body.classList.remove("expanded");
    window.scrollTo(0, 0);
  }
}

landscape.addEventListener("change", syncFullscreen);
window.visualViewport?.addEventListener("resize", syncFullscreen);
window.addEventListener("resize", syncFullscreen);
window.addEventListener("scroll", syncFullscreen);
window.addEventListener("pageshow", syncFullscreen);
syncFullscreen();
