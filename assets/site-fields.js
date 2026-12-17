(() => {
  const data = window.siteData || {};
  const clean = value => typeof value === "string" ? value.trim() : "";
  function contactLinks(data) {
    const phone = clean(data.phone);
    const number = phone.replace(/[ ()-]/g, "");
    const email = clean(data.email);
    const links = {};
    if (/^(?:\+7|8)\d{10}$/.test(number)) {
      links.phone = [phone, "tel:+7" + number.slice(-10)];
    }
    if (/^[a-z0-9._+-]+@[a-z0-9-]+(?:\.[a-z0-9-]+)+$/i.test(email)) {
      links.email = [email, "mailto:" + email];
    }
    return links;
  }
  const links = contactLinks(data);
  const account = clean(data.account);
  if (/^https:\/\//i.test(account) && URL.canParse?.(account)) {
    const url = new URL(account);
    if (!url.username && !url.password) links.account = ["Личный кабинет", url.href];
  }
  document.querySelectorAll("a[data-site]").forEach(link => {
    const key = link.dataset.site;
    const office = link.closest("[data-office]")?.dataset.office;
    const entry = office ? contactLinks(data.offices?.[office] || {})[key] : links[key];
    link.textContent = entry?.[0] || link.dataset.placeholder || ({phone: "+7 (XXX) XXX-XX-XX", email: "info@пример.рф", account: "Личный кабинет"})[key];
    if (entry) link.href = entry[1];
    else link.removeAttribute("href");
  });
  document.querySelectorAll("[data-hint]").forEach(field => {
    field.placeholder = clean(data.hints?.[field.dataset.hint]) || field.getAttribute("aria-label");
  });
})();
