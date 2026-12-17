(() => {
  // Координаты центров в системе карты Figma 1920 × 909.
  const cities = [
    ["Астрахань", "AST", 472.46, 847.09],
    ["Барнаул", "ALT", 778.54, 753.99],
    ["Белгород", "BEL", 374.36, 792.24],
    ["Бийск", "ALT", 790.84, 765.47],
    ["Брянск", "BRY", 355.32, 755.48],
    ["Великий Новгород", "NGR", 328.82, 674.77],
    ["Владимир", "VLA", 407.08, 712.73],
    ["Волгоград", "VGG", 442.25, 817.19],
    ["Воронеж", "VOR", 396.74, 777.71, "voronezh"],
    ["Екатеринбург", "SVE", 580.07, 701.73],
    ["Иваново", "IVA", 411.93, 699.20],
    ["Йошкар-Ола", "ME", 471.25, 704.93, "yoshkar"],
    ["Казань", "TA", 481.61, 717.82],
    ["Калуга", "KLU", 371.58, 737.03],
    ["Киров", "KIR", 486.39, 673.45],
    ["Кострома", "KOS", 411.53, 687.01],
    ["Краснодар", "KDA", 394.82, 863.20],
    ["Магнитогорск", "CHE", 566.15, 753.13],
    ["Майкоп", "AD", 404.46, 868.33],
    ["Москва", "MOW", 383.19, 718.44],
    ["Нижний Новгород", "NIZ", 437.90, 709.69, "nn"],
    ["Омск", "OMS", 689.00, 729.99],
    ["Орёл", "ORL", 369.93, 759.41],
    ["Пенза", "PNZ", 446.57, 756.16],
    ["Ростов-на-Дону", "ROS", 401.04, 836.01, "rostov"],
    ["Санкт-Петербург", "SPE", 320.82, 651.15],
    ["Саранск", "MO", 448.00, 741.83],
    ["Саратов", "SAR", 455.27, 779.46],
    ["Ставрополь", "STA", 420.46, 863.10],
    ["Тверь", "TVE", 368.64, 701.42],
    ["Тула", "TUL", 383.19, 741.75, "tula"],
    ["Ульяновск", "ULY", 475.56, 739.97],
    ["Уфа", "BA", 540.39, 733.71],
    ["Чебоксары", "CU", 465.68, 712.50],
    ["Ярославль", "YAR", 402.60, 689.28]
  ];
  const map = document.querySelector(".russia-map");
  const list = document.querySelector("#cities");
  const bar = document.querySelector(".city-scroll input");
  const offices = document.querySelector(".office-list");
  for (const [name, region, x, y, office] of cities) {
    const item = document.createElement("li");
    item.dataset.region = "RU-" + region;
    item.textContent = name;
    item.classList.toggle("has-office", !!office);
    list.append(item);
    const dot = document.createElement("i");
    dot.className = office ? "office-dot" : "";
    dot.style.left = x / 19.2 + "%";
    dot.style.top = y / 9.09 + "%";
    map.append(dot);
  }

  for (const id of ["nn", "rostov", "yoshkar", "tula", "voronezh"]) {
    const card = document.createElement("article");
    card.dataset.office = id;
    card.innerHTML = '<h4></h4><div class="office-data"><span></span><div><a data-site="phone"></a><a data-site="email"></a></div></div>';
    card.querySelector("h4").textContent = "г. " + cities.find(city => city[4] === id)[0];
    const address = window.siteData?.offices?.[id]?.address;
    card.querySelector("span").textContent = typeof address === "string" && address.trim() || "Адрес уточняется";
    offices.append(card);
  }
  const desktop = matchMedia("(min-width: 1025px)");
  function bindLinks() {
    document.querySelectorAll("[data-section],[data-social]").forEach(link => {
      const key = link.dataset.section;
      link.removeAttribute("href");
      if (key === "contacts" && !desktop.matches) return;
      const value = key ? window.siteData?.sections?.[key] || "#" + key :
        window.siteData?.social?.[link.dataset.social];
      if (typeof value !== "string") return;
      if (key && value.startsWith("#") && document.getElementById(value.slice(1))) {
        link.href = value;
        return;
      }
      if (!URL.canParse?.(value)) return;
      const url = new URL(value);
      if (url.protocol === "https:" && !url.username && !url.password) link.href = url.href;
    });
  }
  bindLinks();
  desktop.addEventListener("change", bindLinks);

  const panel = list.closest(".city-scroll");
  function highlight(region) {
    panel.dispatchEvent(new CustomEvent("regionchange", { bubbles: true, detail: region }));
  }
  list.addEventListener("pointerover", event => highlight(event.target.dataset.region));
  list.addEventListener("pointerleave", () => highlight(null));

  function scrollCities() {
    list.scrollTop = (list.scrollHeight - list.clientHeight) * bar.valueAsNumber / bar.max;
    bar.setAttribute("aria-valuetext", Math.round(bar.valueAsNumber / 10) + "%");
  }
  bar.addEventListener("input", scrollCities);
  panel.addEventListener("wheel", event => {
    if (event.ctrlKey || !event.deltaY) return;
    event.preventDefault();
    const scale = [1, parseFloat(getComputedStyle(list).lineHeight), list.clientHeight][event.deltaMode];
    list.scrollTop += event.deltaY * scale;
  }, { passive: false });
  list.addEventListener("scroll", () => {
    const distance = list.scrollHeight - list.clientHeight;
    if (distance > 0) bar.valueAsNumber = list.scrollTop * bar.max / distance;
    bar.setAttribute("aria-valuetext", Math.round(bar.valueAsNumber / 10) + "%");
    highlight(list.querySelector("li:hover")?.dataset.region);
  });
  new ResizeObserver(scrollCities).observe(list);
  document.fonts.ready.then(scrollCities);
})();
