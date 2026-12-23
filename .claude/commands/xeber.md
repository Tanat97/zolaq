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
5. **Dərc:** işlət: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File derc.ps1`. Skript xəbərləri vaciblik balına görə düzür, növbəti araşdırmaya qədər bərabər fasilələrlə vaxt verir, səhifəni qurur və GitHub-a göndərir. Xəta verirsə, xəbər faylındakı səbəbi düzəlt. Yoxlamanı söndürmə, skriptləri dəyişmə, `git push --force` işlətmə.

`xeber-axtaran`, `fakt-yoxlayan`, `tercumeci-yazar` agent növləri yoxdursa, `.claude/agents/` qovluğundakı təlimatları oxu və işi həmin qaydalarla özün gör.
Yeni və etibarlı xəbər yoxdursa, heç nə dərc etmə. Boşluğu doldurmaq üçün zəif xəbər götürmə.
Sonda qısa hesabat ver: neçə xəbər növbəyə qoyuldu, hansı fasilə ilə çıxacaq, hansılar niyə rədd edildi.
