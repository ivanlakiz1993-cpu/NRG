(() => {
  const cities = [
    ["Астрахань", "AST"],
    ["Барнаул", "ALT"],
    ["Белгород", "BEL"],
    ["Бийск", "ALT"],
    ["Брянск", "BRY"],
    ["Великий Новгород", "NGR"],
    ["Владимир", "VLA"],
    ["Волгоград", "VGG"],
    ["Воронеж", "VOR", "voronezh"],
    ["Екатеринбург", "SVE"],
    ["Иваново", "IVA"],
    ["Йошкар-Ола", "ME", "yoshkar"],
    ["Казань", "TA"],
    ["Калуга", "KLU"],
    ["Киров", "KIR"],
    ["Кострома", "KOS"],
    ["Краснодар", "KDA"],
    ["Магнитогорск", "CHE"],
    ["Майкоп", "AD"],
    ["Москва", "MOW"],
    ["Нижний Новгород", "NIZ", "nn"],
    ["Омск", "OMS"],
    ["Орёл", "ORL"],
    ["Пенза", "PNZ"],
    ["Ростов-на-Дону", "ROS", "rostov"],
    ["Санкт-Петербург", "SPE"],
    ["Саранск", "MO"],
    ["Саратов", "SAR"],
    ["Ставрополь", "STA"],
    ["Тверь", "TVE"],
    ["Тула", "TUL", "tula"],
    ["Ульяновск", "ULY"],
    ["Уфа", "BA"],
    ["Чебоксары", "CU"],
    ["Ярославль", "YAR"]
  ];
  const list = document.querySelector("#cities");
  const bar = document.querySelector(".city-scroll input");
  const offices = document.querySelector(".office-list");
  for (const [name, region, office] of cities) {
    const item = document.createElement("li");
    item.dataset.region = "RU-" + region;
    item.textContent = name;
    item.classList.toggle("has-office", !!office);
    list.append(item);
  }

  for (const id of ["nn", "rostov", "yoshkar", "tula", "voronezh"]) {
    const card = document.createElement("article");
    card.dataset.office = id;
    card.innerHTML = '<h4></h4><div class="office-data"><span></span><div><a data-site="phone"></a><a data-site="email"></a></div></div>';
    card.querySelector("h4").textContent = "г. " + cities.find(city => city[2] === id)[0];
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
  });
  new ResizeObserver(scrollCities).observe(list);
  document.fonts.ready.then(scrollCities);
})();
