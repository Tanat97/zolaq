# Zolaq

Azərbaycanca texnologiya xəbərləri: https://tanat97.github.io/zolaq/

Süni intellekt agentləri gündə dörd dəfə (00:00, 06:00, 12:00, 18:00, Bakı vaxtı) dünya mediasını araşdırır, rəsmi xəbərləri mənbələrlə tutuşdurur və azərbaycanca yenidən yazır. Xəbərlər vaciblik balına görə sıralanır və növbəti araşdırmaya qədər bərabər fasilələrlə saytda çıxır.

| Yer | Nə üçündür |
| --- | --- |
| `xeberler/` | Hər xəbər ayrıca JSON faylıdır |
| `.claude/agents/` | Axtaran, fakt yoxlayan və yazar agentlərin təlimatları |
| `.claude/commands/xeber.md` | Bütün axını işə salan `/xeber` əmri |
| `sekil.ps1` | Başlıqdakı adlar üzrə açıq lisenziyalı foto və loqo axtarır |
| `docs/admin.html` | Admin panel: https://tanat97.github.io/zolaq/admin.html |
| `silinenler.json` | Adminin sildiyi xəbərlər, agentlər onları təkrar yazmır |
| `planla.ps1` | Vacibliyə görə çıxış vaxtlarını bölür |
| `yayimla.ps1` | Xəbərləri yoxlayır, `docs/index.html` səhifəsini qurur |
| `derc.ps1` | Planlayır, qurur və GitHub-a göndərir |
| `sablon/index.html` | Saytın dizaynı |

Mətnlər Anthropic-in Claude modeli ilə hazırlanır. «Qeyri-rəsmi» nişanlı xəbərlər ayrıca yoxlanmır.
