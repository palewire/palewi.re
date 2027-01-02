// Search and filter the list on /code/. Without JavaScript the full list stays visible.
(() => {
  const form = document.querySelector(".code-filter");
  if (!form) return;
  const items = [...document.querySelectorAll(".code-category li")];
  const sections = [...document.querySelectorAll(".code-category")];
  const names = ["kind", "topic", "language"];

  for (const name of names) {
    let values = [...new Set(items.map((item) => item.firstElementChild.dataset[name]).filter(Boolean))];
    if (name !== "kind") values = values.sort();
    for (const value of values) form.elements[name].add(new Option(value, value));
  }

  const update = () => {
    const words = form.elements.q.value.toLowerCase().split(/\s+/).filter(Boolean);
    let shown = 0;
    for (const item of items) {
      const text = item.textContent.toLowerCase();
      const match =
        words.every((word) => text.includes(word)) &&
        names.every((name) => !form.elements[name].value || item.firstElementChild.dataset[name] === form.elements[name].value);
      item.hidden = !match;
      if (match) shown += 1;
    }
    for (const section of sections) section.hidden = !section.querySelector("li:not([hidden])");
    form.querySelector(".code-filter-count").textContent = `Showing ${shown} of ${items.length} projects`;
  };

  form.addEventListener("input", update);
  form.addEventListener("submit", (event) => event.preventDefault());
  form.hidden = false;
  update();
})();
