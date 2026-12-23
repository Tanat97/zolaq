---
description: Yeni texnologiya xəbərlərini tapır, yoxlayır, vaciblik sırasına düzür və bərabər fasilələrlə çıxmaq üçün saytın növbəsinə qoyur
argument-hint: "[son neçə saat, məs. 6]"
---
Zolaq saytını yenilə. Vaxt aralığı: son $ARGUMENTS saat (boşdursa, son 7 saat). Bütün əmrlər bu layihənin qovluğunda işləyir.

0. **Hazırlıq:** `git pull --ff-only`. Alınmasa, dayan və səbəbini yaz.
1. **Axtarış:** `xeber-axtaran` agentinə vaxt aralığını ver, altı mövzunun hamısı üzrə namizədləri al. Hədəf bir araşdırmada 6–12 xəbərdir.
2. **Yoxlama:** rəsmi namizədləri `fakt-yoxlayan` agentinə ver (ən çoxu iki agent, siyahını aralarında böl). RƏDD edilənləri burax. Qeyri-rəsmi namizədlər (trend, sızma, viral) bu addımdan keçmədən yazıya gedir.
3. **Yazı:** qəbul edilənləri faktları, URL-ləri və video linkləri ilə `tercumeci-yazar` agentinə ver. Hər xəbərə vaciblik balı verilir.
4. **Redaktə:** yeni rəsmi faylları `fakt-yoxlayan` agentinə B rejimində yoxlat, səhvləri düzəlt. Düzəlməyən yazını sil, amma yalnız bu işdə yaranmış faylları.
5. **Şəkil (məcburi, şəkilsiz xəbər dərc olunmur):** YouTube videosu olmayan hər yeni xəbərə şəkil tap. Axtarış sözlərini **xəbərin başlığından** götür, ümumi mövzu axtarma.
   - Başlıqdakı xüsusi adları çıxar: məhsul, şirkət, şəxs, tətbiq, cihaz, yer. İngiliscə rəsmi yazılışı ilə, ən vacibi birinci. «Roblox uşaqların təhlükəsizliyi işində Montana ilə razılaşıb» → `"Roblox,Montana"`. «METR: Anthropic-in agentləri...» → `"Anthropic,METR"`. Çoxmənalı adı dəqiqləşdir: «Gemini» → `Google Gemini`, «Arc» → `Arc browser`.
   - İşlət (tək-tək, paralel yox, bir çağırışda ən çoxu 4 ad): `powershell.exe -NoProfile -ExecutionPolicy Bypass -File sekil.ps1 "Roblox,Montana" -Vereq C:\Users\ilkin.ahmedov\AppData\Local\Temp\zolaq-sekil.png`. Sonra həmin PNG faylını aç və nömrələnmiş şəkillərə **gözlə bax**.
   - Seçim sırası: (1) başlıqdakı əsas məhsulun, şəxsin və ya cihazın fotosu, ya da ekran görüntüsü; (2) şirkətin adı görünən binası; (3) rəsmi loqo (`"logo": true`). Əsas ad xəbərin kim və ya nə haqqında olduğudur: Roblox xəbərinə Roblox lazımdır, Montana binası yox.
   - **Qadağandır:** başlıqda adı olmayan ümumi foto (server zalı, kompüterdə işləyən adam, təsadüfi ofis), eyni adlı başqa şey (Bixby körpüsü, Claude adlı adam, Barclays Center). Ümumi fotodansa loqo yaxşıdır.
   - Seçdiyin `"sekil"` sətrini olduğu kimi xəbər faylına, `"etibar"` sahəsindən əvvəl əlavə et. Foto xəbərin özünü yox, köhnə və ya oxşar bir şeyi göstərirsə, obyektə qısa `"izah"` yaz (məsələn: "Arxiv fotosu: əvvəlki nəsil Exynos çipi").
   - Son yoxlama: başlığı və şəkli yan-yana qoy. Oxucu yalnız şəklə baxıb xəbərin kim və ya nə haqqında olduğunu anlamırsa, başqasını seç. Eyni fotonu iki xəbərdə işlətmə (loqo təkrarlana bilər).
   - Ad üzrə heç nə çıxmasa, başlıqdakı digər adları və ya məhsulun sahibi olan şirkəti yoxla (Grok → `xAI`). Yenə yoxdursa, xəbəri dərc etmə: bu işdə yaratdığın faylı sil və hesabatda adını yaz.
   - Başqa saytdan, xəbər agentliyindən və ya Google-dan şəkil götürmə.
6. **Dərc:** işlət: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File derc.ps1`. Skript xəbərləri vaciblik balına görə düzür, növbəti araşdırmaya qədər bərabər fasilələrlə vaxt verir, səhifəni qurur və GitHub-a göndərir. Xəta verirsə, xəbər faylındakı səbəbi düzəlt. Skript admin paneldə edilən dəyişiklikləri özü götürür. Adminin yazdığı və ya düzəltdiyi mətni dəyişmə, `"sabit": true` olan xəbərin vaxtına toxunma. Yoxlamanı söndürmə, skriptləri dəyişmə, `git push --force` işlətmə.

`xeber-axtaran`, `fakt-yoxlayan`, `tercumeci-yazar` agent növləri yoxdursa, `.claude/agents/` qovluğundakı təlimatları oxu və işi həmin qaydalarla özün gör.
Yeni və etibarlı xəbər yoxdursa, heç nə dərc etmə. Boşluğu doldurmaq üçün zəif xəbər götürmə.
Sonda qısa hesabat ver: neçə xəbər növbəyə qoyuldu, hansı fasilə ilə çıxacaq, hansılar niyə rədd edildi.
