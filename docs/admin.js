// Zolaq admin paneli: xəbərləri birbaşa GitHub reposuna yazır. Açar yalnız api.github.com-a göndərilir.
(() => {
"use strict";
const SAHIB = "Tanat97", REPO = "zolaq", BUDAQ = "main", YER = "zolaq-admin-acar";
const MOVZU = ["Süni intellekt", "Siyasət və çiplər", "İnvestorlar və müsahibələr", "Şirkətlər və startaplar", "İstifadəçi yenilikləri", "Trendlər"];
const ETIBAR = ["iki mənbə", "rəsmi mənbə", "tək mənbə", "qeyri-rəsmi"];
const SIRA = ["id", "tarix", "movzu", "basliq", "xulase", "metn", "niye", "qeyd", "video", "vaciblik", "sabit", "cixis", "sekil", "etibar", "menbeler"];
const $ = i => document.getElementById(i);
const baki = () => new Date(Date.now() + 144e5).toISOString().slice(0, 16);
const yt = u => { const m = /^https:\/\/(?:(?:www\.|m\.)?youtube\.com\/(?:watch\?v=|live\/)|youtu\.be\/)([\w-]{11})/.exec(u || ""); return m && m[1]; };
const https = u => { try { return new URL(u).protocol === "https:"; } catch { return false; } };
const host = u => new URL(u).hostname.replace(/^www\./, "");
const el = (t, p = {}, ...c) => { const n = Object.assign(document.createElement(t), p); n.append(...c); return n; };
const kicik = s => s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/ı/g, "i").replace(/ə/g, "e");
let acar = "", bas = "", X = [], silinen = [], sablon = "", cari = null, sekil = null, yuk = null;

const mesaj = (t, xeta) => { $("mesaj").hidden = !t; $("mesaj").className = xeta ? "xeta" : ""; $("mesaj").firstElementChild.textContent = t || ""; };
const goster = v => { $("giris").hidden = v !== "giris"; $("lentv").hidden = v !== "lent"; $("forma").hidden = v !== "forma"; $("cix").hidden = v === "giris"; scrollTo(0, 0); };
const b64 = b => { let s = ""; for (let i = 0; i < b.length; i += 32768) s += String.fromCharCode(...b.subarray(i, i + 32768)); return btoa(s); };
const metnB64 = t => b64(new TextEncoder().encode(t));

async function gql(query, variables) {
  let r;
  try { r = await fetch("https://api.github.com/graphql", { method: "POST", headers: { Authorization: "Bearer " + acar }, body: JSON.stringify({ query, variables }) }); }
  catch { throw new Error("GitHub-a qoşulmaq olmadı. İnterneti yoxlayıb yenidən cəhd edin."); }
  if (r.status === 401) { const e = new Error("Açar düzgün deyil və ya vaxtı bitib. Yeni açar yaradın."); e.cixis = true; throw e; }
  const j = await r.json().catch(() => ({}));
  if (!r.ok || j.errors) {
    const m = (j.errors || []).map(e => e.message).join("; ") || j.message || "HTTP " + r.status, e = new Error(m);
    e.kohne = (j.errors || []).some(x => x.type === "STALE_DATA") || /expected branch to point to|expectedHeadOid/i.test(m);
    if (/not accessible by personal access token/i.test(m)) e.message = "Bu açarın yazmaq icazəsi yoxdur. «Contents: Read and write» və zolaq reposu seçilmiş yeni açar yaradın.";
    throw e;
  }
  return j.data;
}
async function yukle() {
  const d = await gql(`query($o:String!,$n:String!){repository(owner:$o,name:$n){ref(qualifiedName:"refs/heads/${BUDAQ}"){target{oid ... on Commit{
    x:file(path:"xeberler"){object{... on Tree{entries{name object{... on Blob{text}}}}}} t:file(path:"sablon/index.html"){object{... on Blob{text}}} s:file(path:"silinenler.json"){object{... on Blob{text}}}}}}}}`, { o: SAHIB, n: REPO });
  const c = d.repository?.ref?.target;
  if (!c) throw new Error("Bu açar zolaq reposunu görmür. Açar yaradanda həmin reponu seçin.");
  const yeni = c.x.object.entries.filter(f => f.name.endsWith(".json")).map(f => {
    let x; try { x = JSON.parse(f.object.text); } catch { throw new Error("Fayl oxunmadı: " + f.name); }
    return { fayl: f.name, xam: f.object.text, x };
  });
  bas = c.oid; sablon = c.t.object.text; silinen = JSON.parse(c.s?.object?.text || "[]"); X = yeni;
}
const sehife = L => {
  const k = x => x.tarix.length > 10 ? x.tarix : x.tarix + "T99";
  const js = "window.XEBERLER=[\n" + [...L].sort((a, b) => k(a.x) < k(b.x) ? -1 : k(a.x) > k(b.x) ? 1 : 0).map(f => f.xam.trim()).join(",\n") + "\n];";
  if (!sablon.includes("/*XEBERLER*/")) throw new Error("Sayt şablonu dəyişib, səhifəni qurmaq olmadı.");
  return sablon.replace("/*XEBERLER*/", () => js.replace(/</g, "\\u003c"));
};
// deyis: {fayl, xam|null (sil), evvel (redaktəyə başlayanda olan mətn), sekil:{yol,b64}, basliq}
async function gonder(d) {
  for (let i = 0; i < 4; i++) {
    const indi = X.find(f => f.fayl === d.fayl);
    if ((indi ? indi.xam : null) !== d.evvel) throw new Error("Bu xəbər siz redaktə edərkən başqa yerdə dəyişib. Mətninizi kopyalayın, siyahıya qayıdıb xəbəri yenidən açın.");
    const L = X.filter(f => f.fayl !== d.fayl), add = [], del = [];
    if (d.xam) { const x = JSON.parse(d.xam); if (L.some(f => f.x.id === x.id)) throw new Error("Bu adda xəbər artıq var. Başlığı bir az dəyişin."); L.push({ fayl: d.fayl, xam: d.xam, x }); add.push({ path: "xeberler/" + d.fayl, contents: metnB64(d.xam) }); }
    else {
      if (!L.length) throw new Error("Saytda ən azı bir xəbər qalmalıdır.");
      del.push({ path: "xeberler/" + d.fayl });
      silinen = [...silinen, { id: indi.x.id, basliq: indi.x.basliq, url: indi.x.menbeler?.[0]?.url || "", tarix: baki() }];
      add.push({ path: "silinenler.json", contents: metnB64(JSON.stringify(silinen, null, 1) + "\n") });
    }
    if (d.sekil) add.push({ path: "docs/" + d.sekil.yol, contents: d.sekil.b64 });
    const kohne = indi?.x.sekil?.url;
    if (/^sekiller\//.test(kohne || "") && !L.some(f => f.x.sekil?.url === kohne)) del.push({ path: "docs/" + kohne });
    add.push({ path: "docs/index.html", contents: metnB64(sehife(L)) });
    try {
      const r = await gql("mutation($i:CreateCommitOnBranchInput!){createCommitOnBranch(input:$i){commit{oid}}}", { i: { branch: { repositoryNameWithOwner: SAHIB + "/" + REPO, branchName: BUDAQ }, expectedHeadOid: bas, message: { headline: "Admin: " + d.basliq }, fileChanges: { additions: add, deletions: del } } });
      bas = r.createCommitOnBranch.commit.oid; X = L; return;
    } catch (e) { if (!e.kohne) throw e; await yukle(); }
  }
  throw new Error("Sayt bu anda başqa yerdən də yenilənir. Bir dəqiqə sonra yenidən cəhd edin.");
}

const kadr = x => x.sekil?.url || (yt(x.video?.url) ? `https://i.ytimg.com/vi/${yt(x.video.url)}/hqdefault.jpg` : "");
const siyahi = () => {
  const q = kicik($("axtar").value.trim()), v = $("veziyyet").value, t = baki();
  const L = X.filter(f => (!q || kicik(f.x.basliq).includes(q)) && (!v || (v === "n") === (f.x.cixis > t))).sort((a, b) => ((a.x.cixis || "") + a.x.tarix) < ((b.x.cixis || "") + b.x.tarix) ? 1 : -1);
  $("say").textContent = `${X.length} xəbər, ${X.filter(f => f.x.cixis > t).length} növbədə`;
  $("siyahi").replaceChildren(...L.map(f => {
    const k = kadr(f.x), b = el("button", { className: "d", type: "button", textContent: "Redaktə et" });
    b.onclick = () => ac(f);
    b.setAttribute("aria-label", "Redaktə et: " + f.x.basliq);
    return el("li", {}, k ? el("img", { src: k, alt: "", loading: "lazy" }) : el("div", { className: "bosk" }),
      el("div", {}, el("b", { textContent: f.x.basliq }), el("span", { textContent: `${f.x.movzu} · ${f.x.tarix.replace("T", " ")} · ${f.x.cixis > t ? "növbədə: " + f.x.cixis.replace("T", " ") : "saytda"}` })), b);
  }));
  if (!L.length) $("siyahi").append(el("li", { textContent: "Uyğun xəbər yoxdur." }));
};
const menbe = (m = {}) => {
  const s = el("div", { className: "mn" }), a = el("input", { value: m.ad || "", placeholder: "Adı, məsələn Reuters" }), u = el("input", { value: m.url || "", placeholder: "https://", type: "url" }), b = el("button", { className: "d", type: "button", textContent: "Çıxar" });
  a.setAttribute("aria-label", "Mənbənin adı"); u.setAttribute("aria-label", "Mənbənin linki");
  b.onclick = () => s.remove(); s.append(a, u, b); $("menbe").append(s);
};
const sekilGoster = () => {
  const u = yuk ? yuk.goster : sekil?.url || kadr({ video: { url: $("vurl").value.trim() } });
  $("sk").hidden = !u; if (u) $("sk").src = u; else $("sk").removeAttribute("src");
  $("sk").style.objectFit = !yuk && sekil?.logo ? "contain" : "";
  $("skq").textContent = yuk || sekil ? "Seçilmiş şəkil" : u ? "Videonun kadrı göstəriləcək" : "Şəkil seçilməyib. Şəkilsiz xəbər yayımlanmır.";
  $("sksil").hidden = !(yuk || sekil);
};
function ac(f) {
  cari = f; const x = f ? f.x : { tarix: baki(), movzu: MOVZU[0], etibar: ETIBAR[2], metn: [], menbeler: [] }, t = baki();
  mesaj(""); yuk = null; sekil = x.sekil ? { ...x.sekil } : null;
  $("fb").textContent = f ? "Xəbəri redaktə et" : "Yeni xəbər";
  for (const k of ["basliq", "xulase", "niye", "qeyd", "movzu", "etibar"]) $(k).value = x[k] || "";
  $("vaciblik").value = x.vaciblik ?? 5; $("metn").value = x.metn.join("\n\n");
  $("tarix").value = x.tarix.slice(0, 10); $("saat").value = x.tarix.slice(11, 16);
  $("vad").value = x.video?.ad || ""; $("vurl").value = x.video?.url || "";
  const S = f && !(x.cixis > t) ? [["q", "Artıq saytdadır"], ["v", "Gizlət və seçdiyim vaxtda çıxar"]] : f ? [["q", "Növbədəki vaxtında: " + x.cixis.replace("T", " ")], ["i", "Dərhal"], ["v", "Seçdiyim vaxtda"]] : [["i", "Dərhal"], ["v", "Seçdiyim vaxtda"]];
  $("nece").replaceChildren(...S.map(([v, a]) => el("option", { value: v, textContent: a })));
  $("cixis").value = x.cixis > t ? x.cixis : ""; $("cixv").hidden = true;
  $("menbe").replaceChildren(); (x.menbeler?.length ? x.menbeler : [{}]).forEach(menbe);
  $("skad").value = x.sekil?.ad || ""; $("skiz").value = x.sekil?.izah || ""; $("fayl").value = ""; $("cs").value = ""; $("tapilan").replaceChildren();
  $("sil").hidden = !f; $("yaz").textContent = f ? "Yadda saxla" : "Yayımla"; sekilGoster(); goster("forma");
}
const slug = s => { let r = kicik(s).replace(/[^a-z0-9]+/g, "-").replace(/^-+/, "").slice(0, 50).replace(/-+$/, "") || "xeber"; if (["lent", "haqqinda"].includes(r)) r += "-xeber"; const e = r; for (let i = 2; X.some(f => f.x.id === r); i++) r = e + "-" + i; return r; };
function yig() {
  const x = cari ? JSON.parse(JSON.stringify(cari.x)) : {}, E = [], v = k => $(k).value.trim(), t = baki();
  for (const [k, a] of [["basliq", "Başlıq"], ["xulase", "Qısa məzmun"], ["niye", "«Niyə vacibdir»"]]) { x[k] = v(k).replace(/\s+/g, " "); if (!x[k]) E.push(a + " boşdur."); }
  x.movzu = v("movzu"); x.etibar = v("etibar");
  if (v("qeyd")) x.qeyd = v("qeyd"); else delete x.qeyd;
  x.metn = $("metn").value.split(/\n\s*\n/).map(p => p.replace(/\s+/g, " ").trim()).filter(Boolean);
  if (x.metn.length < 2) E.push("Tam mətndə ən azı iki abzas olmalıdır, aralarında boş sətir qoyun.");
  if (!v("tarix")) E.push("Xəbərin tarixini seçin.");
  x.tarix = v("tarix") + (v("saat") ? "T" + v("saat") : ""); if (x.tarix > t) E.push("Xəbərin tarixi gələcəkdə ola bilməz. Sonra çıxması üçün «Saytda çıxma vaxtı»ndan istifadə edin.");
  const vc = Number(v("vaciblik")); if (Number.isInteger(vc) && vc >= 1 && vc <= 10) x.vaciblik = vc; else E.push("Vaciblik 1 ilə 10 arasında tam ədəd olmalıdır.");
  const n = v("nece");
  if (n === "i") { x.cixis = t; delete x.sabit; }
  if (n === "v") { if (v("cixis") > t) { x.cixis = v("cixis").slice(0, 16); x.sabit = true; } else E.push("Çıxma vaxtı gələcəkdə olmalıdır."); }
  if (v("vurl")) { if (!https(v("vurl"))) E.push("Video linki https:// ilə başlamalıdır."); if (!v("vad")) E.push("Videonun adını yazın."); x.video = { ad: v("vad"), url: v("vurl") }; } else delete x.video;
  x.menbeler = [...$("menbe").children].map(s => { const [a, u] = s.querySelectorAll("input"); return { ad: a.value.trim(), url: u.value.trim() }; }).filter(m => m.ad || m.url);
  if (x.menbeler.some(m => !m.ad || !https(m.url))) E.push("Hər mənbənin adı və https:// ilə başlayan linki olmalıdır.");
  else {
    if (!x.menbeler.length && x.etibar !== "qeyri-rəsmi") E.push("Ən azı bir mənbə yazın və ya etibarı «qeyri-rəsmi» seçin.");
    if (x.etibar === "iki mənbə" && new Set(x.menbeler.map(m => host(m.url))).size < 2) E.push("«İki mənbə» üçün iki ayrı saytın linki lazımdır.");
    const s = x.menbeler[0] && X.find(f => f !== cari && f.x.menbeler?.[0]?.url === x.menbeler[0].url); if (s) E.push("Birinci mənbə bu xəbərdə artıq var: " + s.x.basliq);
  }
  if (!cari) x.id = slug(x.basliq);
  let fs = null;
  if (yuk) { fs = { yol: `sekiller/${x.id}-${Date.now().toString(36)}.jpg`, b64: yuk.b64 }; x.sekil = { url: fs.yol, ad: v("skad") }; }
  else if (sekil) x.sekil = { ...sekil, ad: v("skad") }; else delete x.sekil;
  if (x.sekil) { if (v("skiz")) x.sekil.izah = v("skiz"); else delete x.sekil.izah; }
  if (x.sekil && !x.sekil.ad) E.push("Fotonun müəllifini və ya mənbəyini yazın.");
  if (!x.sekil && !yt(x.video?.url)) E.push("Şəkil seçin. Şəkilsiz xəbər yayımlanmır.");
  if (E.length) throw new Error(E.join("\n"));
  const o = {}; for (const k of [...SIRA, ...Object.keys(x)]) if (x[k] !== undefined) o[k] = x[k];
  return { fayl: cari ? cari.fayl : `${x.tarix.slice(0, 10)}-${x.id}.json`, xam: JSON.stringify(o, null, 2) + "\n", evvel: cari ? cari.xam : null, sekil: fs, basliq: x.basliq };
}
const is = async (b, f) => { const D = document.querySelectorAll("button"); D.forEach(x => x.disabled = true); const t = b.textContent; b.textContent = "Gözləyin"; try { await f(); } catch (e) { mesaj(e.message, true); if (e.cixis) cixis(); } finally { b.textContent = t; D.forEach(x => x.disabled = false); } };
const cixis = () => { acar = ""; sessionStorage.removeItem(YER); localStorage.removeItem(YER); X = []; $("siyahi").replaceChildren(); goster("giris"); };
const gir = async () => { await yukle(); siyahi(); goster("lent"); };

$("gf").onsubmit = e => { e.preventDefault(); mesaj(""); is(e.submitter || $("gf").querySelector("button"), async () => { acar = $("acar").value.trim(); await gir(); ($("yadda").checked ? localStorage : sessionStorage).setItem(YER, acar); $("acar").value = ""; }); };
$("cix").onclick = () => { mesaj(""); cixis(); };
$("yeni").onclick = () => ac(null);
$("axtar").oninput = $("veziyyet").onchange = siyahi;
$("legv").onclick = () => { if (confirm("Yadda saxlanmamış dəyişikliklər itəcək. Çıxılsın?")) { mesaj(""); siyahi(); goster("lent"); } };
$("mart").onclick = () => menbe();
$("nece").onchange = () => { $("cixv").hidden = $("nece").value !== "v"; };
$("vurl").oninput = sekilGoster;
$("sksil").onclick = () => { yuk = sekil = null; $("fayl").value = $("skad").value = $("skiz").value = ""; sekilGoster(); };
$("fayl").onchange = async () => {
  const f = $("fayl").files[0]; if (!f) return;
  try {
    const m = await createImageBitmap(f), k = Math.min(1, 1280 / m.width), c = el("canvas", { width: Math.round(m.width * k), height: Math.round(m.height * k) }), g = c.getContext("2d");
    g.fillStyle = "#fff"; g.fillRect(0, 0, c.width, c.height); g.drawImage(m, 0, 0, c.width, c.height);
    const b = await new Promise(r => c.toBlob(r, "image/jpeg", .85));
    yuk = { b64: b64(new Uint8Array(await b.arrayBuffer())), goster: URL.createObjectURL(b) }; if (sekil) $("skad").value = $("skiz").value = ""; sekil = null; mesaj(""); sekilGoster();
  } catch { $("fayl").value = ""; mesaj("Bu şəkil açılmadı. JPG, PNG və ya WebP seçin.", true); }
};
const temiz = s => el("div", { textContent: new DOMParser().parseFromString(s || "", "text/html").body.textContent }).textContent.replace(/\s+/g, " ").trim();
const al = async (u, p) => { try { const r = await fetch(u + "?" + new URLSearchParams(p)); return r.ok ? await r.json() : null; } catch { return null; } };
const COM = "https://commons.wikimedia.org/w/api.php", WD = "https://www.wikidata.org/w/api.php";
const commons = p => al(COM, { action: "query", format: "json", origin: "*", ...p, prop: "imageinfo", iiprop: "url|size|extmetadata", iiurlwidth: 960 });
const enli = (w, h) => w >= 900 && w / h >= 1.15 && w / h <= 2.6;
const fayl = (s, logo, ad) => {
  const i = s.imageinfo?.[0], l = temiz(i?.extmetadata?.LicenseShortName?.value);
  if (!i || !/^(CC BY|CC0|Public domain|PDM)/.test(l) || /NC|ND/.test(l) || (logo ? i.width < 200 : !enli(i.width, i.height))) return null;
  return { t: ad || s.title.replace(/^File:/, ""), s: { url: i.thumburl.replace(/\?.*$/, ""), ad: `${temiz(i.extmetadata.Artist?.value).slice(0, 60) || "Wikimedia Commons"}, ${l}`, sehife: i.descriptionurl, ...(logo ? { logo: true } : {}) } };
};
// rəsmi loqo (P154) və əsas foto (P18)
const wikidata = async q => {
  const E = (await al(WD, { action: "wbsearchentities", format: "json", origin: "*", language: "en", limit: 6, search: q }))?.search || []; if (!E.length) return [];
  const c = (await al(WD, { action: "wbgetentities", format: "json", origin: "*", props: "claims", ids: E.map(x => x.id).join("|") }))?.entities || {}, F = [];
  for (const x of E) for (const p of ["P154", "P18"]) { const L = (c[x.id]?.claims?.[p] || []).filter(k => k.rank !== "deprecated" && k.mainsnak.datavalue), k = L.find(k => k.rank === "preferred") || L.at(-1); if (k) F.push({ n: "File:" + k.mainsnak.datavalue.value.replace(/_/g, " "), logo: p === "P154", ad: (p === "P154" ? "Loqo: " : "") + x.label + (x.description ? ", " + x.description : "") }); }
  if (!F.length) return [];
  const P = Object.values((await commons({ titles: F.map(x => x.n).join("|") }))?.query?.pages || {});
  return F.map(x => { const s = P.find(s => s.title === x.n); return s && fayl(s, x.logo, x.ad); });
};
const openverse = async q => ((await al("https://api.openverse.org/v1/images/", { q, license: "by,by-sa,cc0,pdm", page_size: 20, mature: false }))?.results || []).filter(p => /^https:\/\/live\.staticflickr\.com\//.test(p.url) && enli(p.width, p.height)).map(p => ({ t: p.title || q, s: { url: p.url, ad: `${(p.creator || "Flickr").slice(0, 60)}, ${p.license === "cc0" ? "CC0" : p.license === "pdm" ? "Public domain" : "CC " + p.license.toUpperCase() + " " + p.license_version}`, sehife: p.foreign_landing_url } }));
const kateqoriya = async q => Object.values((await commons({ generator: "categorymembers", gcmtype: "file", gcmlimit: 40, gcmsort: "timestamp", gcmdir: "desc", gcmtitle: "Category:" + q }))?.query?.pages || {}).map(s => fayl(s));
const axtaris = async q => Object.values((await commons({ generator: "search", gsrnamespace: 6, gsrlimit: 30, gsrsearch: q + " filetype:bitmap" }))?.query?.pages || {}).sort((a, b) => a.index - b.index).map(s => fayl(s));
$("cb").onclick = () => is($("cb"), async () => {
  const q = $("cs").value.trim(); if (!q) return; mesaj("");
  const G = new Set(), L = (await Promise.all([wikidata(q), kateqoriya(q), openverse(q), axtaris(q)])).flatMap(l => l.filter(Boolean).slice(0, 8)).filter(x => !G.has(x.s.sehife) && G.add(x.s.sehife));
  $("tapilan").replaceChildren(...L.map(x => {
    const g = el("img", { src: x.s.url, alt: "", loading: "lazy" }), b = el("button", { type: "button" }, g, x.t);
    if (x.s.logo) g.style.cssText = "object-fit:contain;padding:10px;background:#f4f1f8";
    b.onclick = () => { yuk = null; $("fayl").value = ""; sekil = { ...x.s }; $("skad").value = x.s.ad; $("skiz").value = ""; sekilGoster(); $("sk").scrollIntoView({ block: "center" }); };
    return b;
  }));
  if (!L.length) mesaj("Uyğun pulsuz foto tapılmadı. Başqa ad yoxlayın və ya öz şəklinizi yükləyin.", true);
});
$("cs").onkeydown = e => { if (e.key === "Enter") { e.preventDefault(); $("cb").click(); } };
$("forma").onsubmit = e => { e.preventDefault(); is($("yaz"), async () => { const d = yig(); await gonder(d); siyahi(); goster("lent"); mesaj("Yadda saxlandı. Sayt bir-iki dəqiqəyə yenilənəcək."); }); };
$("sil").onclick = () => { if (!confirm(`«${cari.x.basliq}» saytdan silinsin?`)) return; is($("sil"), async () => { await gonder({ fayl: cari.fayl, xam: null, evvel: cari.xam, basliq: "silindi: " + cari.x.basliq }); siyahi(); goster("lent"); mesaj("Xəbər silindi. Sayt bir-iki dəqiqəyə yenilənəcək."); }); };

$("movzu").append(...MOVZU.map(m => el("option", { textContent: m }))); $("etibar").append(...ETIBAR.map(m => el("option", { textContent: m })));
acar = sessionStorage.getItem(YER) || localStorage.getItem(YER) || "";
if (acar) gir().catch(e => { mesaj(e.message, true); if (e.cixis) cixis(); });
})();
