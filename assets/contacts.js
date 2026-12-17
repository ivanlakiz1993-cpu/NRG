(() => {
  // Координаты центров в системе карты Figma 1920 × 909.
  const cities = [
    ["Астрахань", 472.46, 847.09],
    ["Барнаул", 778.54, 753.99],
    ["Белгород", 374.36, 792.24],
    ["Бийск", 790.84, 765.47],
    ["Брянск", 355.32, 755.48],
    ["Великий Новгород", 328.82, 674.77],
    ["Владимир", 407.08, 712.73],
    ["Волгоград", 442.25, 817.19],
    ["Воронеж", 396.74, 777.71, "voronezh"],
    ["Екатеринбург", 580.07, 701.73],
    ["Иваново", 411.93, 699.20],
    ["Йошкар-Ола", 471.25, 704.93, "yoshkar"],
    ["Казань", 481.61, 717.82],
    ["Калуга", 371.58, 737.03],
    ["Киров", 486.39, 673.45],
    ["Кострома", 411.53, 687.01],
    ["Краснодар", 394.82, 863.20],
    ["Магнитогорск", 566.15, 753.13],
    ["Майкоп", 404.46, 868.33],
    ["Москва", 383.19, 718.44],
    ["Нижний Новгород", 437.90, 709.69, "nn"],
    ["Омск", 689.00, 729.99],
    ["Орёл", 369.93, 759.41],
    ["Пенза", 446.57, 756.16],
    ["Ростов-на-Дону", 401.04, 836.01, "rostov"],
    ["Санкт-Петербург", 320.82, 651.15],
    ["Саранск", 448.00, 741.83],
    ["Саратов", 455.27, 779.46],
    ["Ставрополь", 420.46, 863.10],
    ["Тверь", 368.64, 701.42],
    ["Тула", 383.19, 741.75, "tula"],
    ["Ульяновск", 475.56, 739.97],
    ["Уфа", 540.39, 733.71],
    ["Чебоксары", 465.68, 712.50],
    ["Ярославль", 402.60, 689.28]
  ];
  const map = document.querySelector(".russia-map");
  const list = document.querySelector("#cities");
  const bar = document.querySelector(".city-scroll input");
  const offices = document.querySelector(".office-list");
  for (const [name, x, y, office] of cities) {
    const item = document.createElement("li");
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
    card.querySelector("h4").textContent = "г. " + cities.find(city => city[3] === id)[0];
    const address = window.siteData?.offices?.[id]?.address;
    card.querySelector("span").textContent = typeof address === "string" && address.trim() || "Адрес уточняется";
    offices.append(card);
  }
  document.querySelectorAll("[data-social]").forEach(link => {
    const value = window.siteData?.social?.[link.dataset.social];
    if (!URL.canParse?.(value)) return;
    const url = new URL(value);
    if (url.protocol === "https:" && !url.username && !url.password) link.href = url.href;
  });

  function scrollCities() {
    list.scrollTop = (list.scrollHeight - list.clientHeight) * bar.valueAsNumber / bar.max;
    bar.setAttribute("aria-valuetext", Math.round(bar.valueAsNumber / 10) + "%");
  }
  bar.addEventListener("input", scrollCities);
  bar.addEventListener("wheel", event => {
    if (event.ctrlKey || !event.deltaY) return;
    event.preventDefault();
    const scale = [1, parseFloat(getComputedStyle(list).lineHeight), list.clientHeight][event.deltaMode];
    const distance = list.scrollHeight - list.clientHeight;
    if (distance > 0) bar.valueAsNumber += event.deltaY * scale * bar.max / distance;
    scrollCities();
  }, { passive: false });
  new ResizeObserver(scrollCities).observe(list);
  document.fonts.ready.then(scrollCities);
})();
