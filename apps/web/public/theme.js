// Runs before anything is drawn, so the chosen theme never flashes.
(function () {
  var choice = 'dark';
  try { choice = localStorage.getItem('theme') || 'dark'; } catch (e) {}
  var root = document.documentElement;
  var light = choice === 'light' || (choice === 'system' && (root.dataset.theme ? root.dataset.theme === 'light' : matchMedia('(prefers-color-scheme: light)').matches));
  root.dataset.mode = light ? 'light' : 'dark';
})();
