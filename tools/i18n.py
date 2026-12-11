#!/usr/bin/env python3
"""Translation table for JellyPebble -> data/i18n/strings.csv (Godot CSV import).

Keys are the English source strings used in code (Godot auto-translates
Label/Button text that matches a key; formatted strings go through tr()/L.t()
before formatting). Keep every %d / %s placeholder in the same order.
Run:  python3 tools/i18n.py
"""
import csv, os

LANGS = ["en", "az", "ru", "tr"]

# English key -> (az, ru, tr)
T = {
    # ---- home / navigation
    "Play": ("Oyna", "Играть", "Oyna"),
    "Classic": ("Klassik", "Классика", "Klasik"),
    "Levels": ("Səviyyələr", "Уровни", "Seviyeler"),
    "Continue": ("Davam et", "Продолжить", "Devam et"),
    "Best %d": ("Rekord %d", "Рекорд %d", "Rekor %d"),
    "Level %d": ("Səviyyə %d", "Уровень %d", "Seviye %d"),
    "All levels done!": ("Bütün səviyyələr bitdi!", "Все уровни пройдены!", "Tüm seviyeler bitti!"),
    "New classic game": ("Yeni klassik oyun", "Новая классическая игра", "Yeni klasik oyun"),
    "Daily": ("Gündəlik", "Ежедневно", "Günlük"),
    "Shop": ("Mağaza", "Магазин", "Mağaza"),
    "Awards": ("Mükafatlar", "Награды", "Ödüller"),
    "MERGE  PUZZLE": ("BİRLƏŞDİRMƏ  TAPMACASI", "ГОЛОВОЛОМКА  СЛИЯНИЙ", "BİRLEŞTİRME  BULMACASI"),
    "Home": ("Ana səhifə", "Главная", "Ana sayfa"),

    # ---- settings
    "Settings": ("Ayarlar", "Настройки", "Ayarlar"),
    "Music": ("Musiqi", "Музыка", "Müzik"),
    "Sound effects": ("Səs effektləri", "Звуковые эффекты", "Ses efektleri"),
    "Vibration": ("Vibrasiya", "Вибрация", "Titreşim"),
    "Language": ("Dil", "Язык", "Dil"),
    "Reset progress": ("Proqresi sıfırla", "Сбросить прогресс", "İlerlemeyi sıfırla"),
    "Tap again to erase everything": ("Hər şeyi silmək üçün yenə toxun", "Нажми ещё раз, чтобы всё стереть", "Her şeyi silmek için tekrar dokun"),
    "Done": ("Hazır", "Готово", "Tamam"),
    "ON": ("AÇIQ", "ВКЛ", "AÇIK"),
    "OFF": ("BAĞLI", "ВЫКЛ", "KAPALI"),
    "Privacy & ad choices": ("Gizlilik və reklam seçimləri", "Конфиденциальность и реклама", "Gizlilik ve reklam seçenekleri"),
    "Telegram support": ("Telegram dəstək", "Поддержка в Telegram", "Telegram destek"),

    # ---- HUD
    "NEXT": ("NÖVBƏTİ", "ДАЛЕЕ", "SIRADAKİ"),
    "BEST %d": ("REKORD %d", "РЕКОРД %d", "REKOR %d"),
    "DROPS": ("ATIŞ", "БРОСКИ", "ATIŞ"),
    "Lv %d · %s": ("Səv. %d · %s", "Ур. %d · %s", "Sv. %d · %s"),
    "Make %s": ("%s yarat", "Цель: %s", "%s oluştur"),
    "Done!": ("Hazırdır!", "Готово!", "Tamam!"),
    "Make it!": ("Yarat!", "Создай!", "Oluştur!"),
    "%d / %d merges": ("%d / %d birləşmə", "слияний: %d / %d", "%d / %d birleştirme"),
    "Chain ×%d": ("Zəncir ×%d", "Цепочка ×%d", "Zincir ×%d"),

    # ---- pause / game over
    "Paused": ("Fasilə", "Пауза", "Duraklatıldı"),
    "Resume": ("Davam et", "Продолжить", "Devam et"),
    "Restart": ("Yenidən başla", "Заново", "Yeniden başla"),
    "Out of room!": ("Yer qalmadı!", "Нет места!", "Yer kalmadı!"),
    "Out of drops!": ("Atış qalmadı!", "Броски закончились!", "Atış kalmadı!"),
    "SCORE": ("XAL", "ОЧКИ", "PUAN"),
    "★ New best! ★": ("★ Yeni rekord! ★", "★ Новый рекорд! ★", "★ Yeni rekor! ★"),
    "Play again": ("Yenidən oyna", "Играть снова", "Tekrar oyna"),
    "Try again": ("Yenidən cəhd et", "Попробовать снова", "Tekrar dene"),
    "Continue  ▶ Watch ad": ("Davam et  ▶ Reklam", "Продолжить  ▶ Реклама", "Devam et  ▶ Reklam"),
    "+5 drops  ▶ Watch ad": ("+5 atış  ▶ Reklam", "+5 бросков  ▶ Реклама", "+5 atış  ▶ Reklam"),
    "Try again  ▶ Watch ad": ("Yenidən  ▶ Reklam", "Ещё раз  ▶ Реклама", "Tekrar  ▶ Reklam"),
    "The ad was closed before the end, so no reward was given.": (
        "Reklam sona qədər izlənmədi, ona görə mükafat verilmədi.",
        "Реклама закрыта до конца, поэтому награда не выдана.",
        "Reklam sonuna kadar izlenmedi, bu yüzden ödül verilmedi."),
    "No ad is available right now. Check your connection, or start a new round.": (
        "Hazırda reklam yoxdur. İnterneti yoxla və ya yeni raund başla.",
        "Сейчас нет рекламы. Проверь интернет или начни новый раунд.",
        "Şu anda reklam yok. Bağlantını kontrol et veya yeni tur başlat."),

    # ---- level complete / intro / goals
    "Complete!": ("Tamamlandı!", "Пройдено!", "Tamamlandı!"),
    "Next level": ("Növbəti səviyyə", "Следующий уровень", "Sonraki seviye"),
    "Double coins  ▶ Watch ad": ("Sikkələri ikiqat et  ▶ Reklam", "Удвоить монеты  ▶ Реклама", "Altınları ikiye katla  ▶ Reklam"),
    "No ad right now - try again": ("Hazırda reklam yoxdur - yenə cəhd et", "Сейчас нет рекламы - попробуй ещё", "Şu an reklam yok - tekrar dene"),
    "Score %d": ("Xal %d", "Очки: %d", "Puan %d"),
    "+1 %s booster!": ("+1 %s gücləndiricisi!", "+1 бустер: %s!", "+1 %s güçlendiricisi!"),
    "Tap to start": ("Başlamaq üçün toxun", "Нажми, чтобы начать", "Başlamak için dokun"),
    "No drop limit": ("Atış limiti yoxdur", "Без лимита бросков", "Atış sınırı yok"),
    "%d drops": ("%d atış", "Бросков: %d", "%d atış"),
    "Score %d points": ("%d xal topla", "Набери %d очков", "%d puan topla"),
    "Create a %s": ("%s yarat", "Создай: %s", "%s oluştur"),
    "Make %d merges": ("%d birləşmə et", "Сделай слияний: %d", "%d birleştirme yap"),
    "Make a chain of %d merges": ("%d birləşməlik zəncir qur", "Сделай цепочку из %d слияний", "%d birleştirmelik zincir yap"),
    "%s in %d drops": ("%s (%d atışda)", "%s (за %d бросков)", "%s (%d atışta)"),
    "MAKE": ("YARAT", "СОЗДАЙ", "OLUŞTUR"),
    "MERGE": ("BİRLƏŞDİR", "СЛИЯНИЕ", "BİRLEŞTİR"),
    "CHAIN": ("ZƏNCİR", "ЦЕПОЧКА", "ZİNCİR"),

    # ---- tutorial / in-game popups
    "Drag to aim, release to drop": ("Nişan almaq üçün sürüşdür, atmaq üçün burax", "Веди, чтобы прицелиться, отпусти, чтобы бросить", "Nişan almak için kaydır, bırakmak için çek"),
    "Two pebbles of the same color merge into a bigger one!": ("Eyni rəngli iki daş birləşib daha böyüyünə çevrilir!", "Два камешка одного цвета сливаются в больший!", "Aynı renkli iki taş birleşip daha büyüğünü oluşturur!"),
    "Bigger pebbles score more. Quick merges in a row make a chain bonus!": (
        "Böyük daşlar daha çox xal verir. Ard-arda sürətli birləşmələr zəncir bonusu verir!",
        "Большие камешки дают больше очков. Быстрые слияния подряд дают бонус цепочки!",
        "Büyük taşlar daha çok puan verir. Art arda hızlı birleştirmeler zincir bonusu verir!"),
    "Keep pebbles below the red line, or the round ends!": ("Daşları qırmızı xəttin altında saxla, yoxsa raund bitər!", "Держи камешки ниже красной линии, иначе раунд закончится!", "Taşları kırmızı çizginin altında tut, yoksa tur biter!"),
    "Stuck? Tap a booster below to smash, shuffle or upgrade.": ("Çətindir? Aşağıdakı gücləndiricilərdən istifadə et: sındır, qarışdır və ya böyüt.", "Застрял? Нажми бустер внизу: разбить, перемешать или улучшить.", "Zorlandın mı? Aşağıdaki güçlendiricilerle kır, karıştır veya yükselt."),
    "Rescued!": ("Xilas oldun!", "Спасено!", "Kurtarıldı!"),
    "+%d drops!": ("+%d atış!", "+%d бросков!", "+%d atış!"),

    # ---- boosters
    "Hammer": ("Çəkic", "Молот", "Çekiç"),
    "Shuffle": ("Qarışdır", "Перемешать", "Karıştır"),
    "Upgrade": ("Böyüt", "Улучшить", "Yükselt"),
    "Smash any one pebble.": ("İstənilən bir daşı sındır.", "Разбей любой камешек.", "İstediğin bir taşı kır."),
    "Rearrange every pebble in the jar.": ("Qabdakı bütün daşları yenidən düz.", "Перемешай все камешки в банке.", "Kavanozdaki tüm taşları yeniden diz."),
    "Grow one pebble by a level.": ("Bir daşı bir səviyyə böyüt.", "Увеличь камешек на один уровень.", "Bir taşı bir seviye büyüt."),
    "Buy for %d coins": ("%d sikkəyə al", "Купить за %d монет", "%d altına al"),
    "Need %d coins": ("%d sikkə lazımdır", "Нужно монет: %d", "%d altın gerekli"),
    "Free  ▶ Watch ad  (%d left today)": ("Pulsuz  ▶ Reklam  (bu gün %d qaldı)", "Бесплатно  ▶ Реклама  (осталось: %d)", "Ücretsiz  ▶ Reklam  (bugün %d kaldı)"),
    "Not now": ("İndi yox", "Не сейчас", "Şimdi değil"),
    "+1 %s": ("+1 %s", "+1 %s", "+1 %s"),
    "Tap a pebble to smash": ("Sındırmaq üçün daşa toxun", "Нажми на камешек, чтобы разбить", "Kırmak için bir taşa dokun"),
    "Tap a pebble to upgrade": ("Böyütmək üçün daşa toxun", "Нажми на камешек, чтобы улучшить", "Yükseltmek için bir taşa dokun"),
    "Nothing to shuffle yet": ("Hələ qarışdırılacaq bir şey yoxdur", "Пока нечего перемешивать", "Henüz karıştıracak bir şey yok"),
    "Already at max level": ("Artıq maksimum səviyyədədir", "Уже максимальный уровень", "Zaten en yüksek seviyede"),

    # ---- daily reward / challenge
    "Daily Reward": ("Gündəlik mükafat", "Ежедневная награда", "Günlük ödül"),
    "Claim day %d": ("%d-ci günü al", "Забрать: день %d", "%d. günü al"),
    "Come back tomorrow": ("Sabah qayıt", "Возвращайся завтра", "Yarın tekrar gel"),
    "TODAY'S CHALLENGE": ("BUGÜNKÜ TAPŞIRIQ", "ЗАДАНИЕ ДНЯ", "BUGÜNÜN GÖREVİ"),
    "Done! +%d coins earned": ("Hazırdır! +%d sikkə qazanıldı", "Готово! Получено монет: +%d", "Tamam! +%d altın kazanıldı"),
    "Reward: %d coins": ("Mükafat: %d sikkə", "Награда: %d монет", "Ödül: %d altın"),
    "%d / %d  ·  Reward: %d coins": ("%d / %d  ·  Mükafat: %d sikkə", "%d / %d  ·  Награда: %d монет", "%d / %d  ·  Ödül: %d altın"),
    "Day %d": ("Gün %d", "День %d", "Gün %d"),
    "Skin+%d": ("Görünüş+%d", "Скин+%d", "Görünüm+%d"),
    "Close": ("Bağla", "Закрыть", "Kapat"),
    "+%d bonus  ▶ Watch ad": ("+%d bonus  ▶ Reklam", "+%d бонус  ▶ Реклама", "+%d bonus  ▶ Reklam"),
    "Reward claimed": ("Mükafat alındı", "Награда получена", "Ödül alındı"),
    "+%d coins": ("+%d sikkə", "+%d монет", "+%d altın"),
    " · Aurora skin unlocked!": (" · Aurora görünüşü açıldı!", " · Скин «Аврора» открыт!", " · Aurora görünümü açıldı!"),
    "Bonus claimed": ("Bonus alındı", "Бонус получен", "Bonus alındı"),
    "Daily challenge done!": ("Gündəlik tapşırıq tamamlandı!", "Задание дня выполнено!", "Günlük görev tamamlandı!"),
    "Make 40 merges": ("40 birləşmə et", "Сделай 40 слияний", "40 birleştirme yap"),
    "Create a Skyball": ("Səma topu yarat", "Создай Небесный шар", "Gök topu oluştur"),
    "Score 800 in one Classic game": ("Bir klassik oyunda 800 xal topla", "Набери 800 очков в одной классической игре", "Tek bir klasik oyunda 800 puan topla"),
    "Complete 2 levels": ("2 səviyyəni tamamla", "Пройди 2 уровня", "2 seviye tamamla"),
    "Make a chain of 3": ("3-lük zəncir qur", "Сделай цепочку из 3", "3'lü zincir yap"),
    "Create an Iris": ("Süsən yarat", "Создай Ирис", "Süsen oluştur"),

    # ---- achievements
    "Achievements": ("Nailiyyətlər", "Достижения", "Başarılar"),
    "First Merge": ("İlk birləşmə", "Первое слияние", "İlk birleştirme"),
    "Merge two pebbles": ("İki daşı birləşdir", "Соедини два камешка", "İki taşı birleştir"),
    "Chain Reaction": ("Zəncirvari reaksiya", "Цепная реакция", "Zincirleme reaksiyon"),
    "Make your first chain": ("İlk zəncirini qur", "Сделай первую цепочку", "İlk zincirini yap"),
    "Deep Water": ("Dərin sular", "Глубокие воды", "Derin sular"),
    "Create a Lagoon (level 5)": ("Laqun yarat (5-ci səviyyə)", "Создай Лагуну (уровень 5)", "Lagün oluştur (seviye 5)"),
    "Four Digits": ("Dörd rəqəm", "Четыре цифры", "Dört basamak"),
    "Score 1,000 in Classic": ("Klassikdə 1 000 xal topla", "Набери 1 000 очков в классике", "Klasikte 1.000 puan topla"),
    "Domino": ("Domino", "Домино", "Domino"),
    "Make a chain of 4": ("4-lük zəncir qur", "Сделай цепочку из 4", "4'lü zincir yap"),
    "Getting Good": ("Əla gedir", "Неплохо!", "İyi gidiyor"),
    "Complete 10 levels": ("10 səviyyəni tamamla", "Пройди 10 уровней", "10 seviye tamamla"),
    "Plum Perfect": ("Mükəmməl gavalı", "Идеальная слива", "Mükemmel erik"),
    "Create a Plum (level 8)": ("Gavalı yarat (8-ci səviyyə)", "Создай Сливу (уровень 8)", "Erik oluştur (seviye 8)"),
    "Regular": ("Daimi oyunçu", "Постоянный игрок", "Müdavim"),
    "Claim 7 daily rewards": ("7 gündəlik mükafat al", "Забери 7 ежедневных наград", "7 günlük ödül al"),
    "Merge Maniac": ("Birləşmə manyakı", "Маньяк слияний", "Birleştirme manyağı"),
    "Make 500 merges": ("500 birləşmə et", "Сделай 500 слияний", "500 birleştirme yap"),
    "High Roller": ("Böyük oyunçu", "Крупная игра", "Büyük oyuncu"),
    "Score 5,000 in Classic": ("Klassikdə 5 000 xal topla", "Набери 5 000 очков в классике", "Klasikte 5.000 puan topla"),
    "On a Roll": ("Dayanmadan", "На волне", "Durdurulamaz"),
    "Complete 30 levels": ("30 səviyyəni tamamla", "Пройди 30 уровней", "30 seviye tamamla"),
    "Moonrise": ("Ay doğuşu", "Восход луны", "Ay doğuşu"),
    "Create a Moonpebble (level 10)": ("Ay daşı yarat (10-cu səviyyə)", "Создай Лунный камешек (уровень 10)", "Ay taşı oluştur (seviye 10)"),
    "Pebble Master": ("Daş ustası", "Мастер камешков", "Taş ustası"),
    "Complete 60 levels": ("60 səviyyəni tamamla", "Пройди 60 уровней", "60 seviye tamamla"),
    "Pebble Legend": ("Daş əfsanəsi", "Легенда камешков", "Taş efsanesi"),
    "Complete all 100 levels": ("Bütün 100 səviyyəni tamamla", "Пройди все 100 уровней", "100 seviyenin hepsini tamamla"),

    # ---- shop
    "Pebbles": ("Daşlar", "Камешки", "Taşlar"),
    "Jars": ("Qablar", "Банки", "Kavanozlar"),
    "Scenes": ("Fonlar", "Фоны", "Arka planlar"),
    "Effects": ("Effektlər", "Эффекты", "Efektler"),
    "Boosters": ("Gücləndiricilər", "Бустеры", "Güçlendiriciler"),
    "Selected": ("Seçilib", "Выбрано", "Seçildi"),
    "Select": ("Seç", "Выбрать", "Seç"),
    "Day 7 reward": ("7-ci gün mükafatı", "Награда 7-го дня", "7. gün ödülü"),
    "%d coins": ("%d sikkə", "%d монет", "%d altın"),
    "%s unlocked!": ("%s açıldı!", "Открыто: %s!", "%s açıldı!"),
    "You have %d": ("Səndə %d var", "У тебя: %d", "Sende %d var"),
    "Pastel": ("Pastel", "Пастель", "Pastel"),
    "Gemstone": ("Qiymətli daş", "Самоцветы", "Değerli taş"),
    "Candy Pop": ("Konfet", "Карамель", "Şeker"),
    "Aurora": ("Aurora", "Аврора", "Aurora"),
    "Glass": ("Şüşə", "Стекло", "Cam"),
    "Mint": ("Nanə", "Мята", "Nane"),
    "Peach Wood": ("Şaftalı ağacı", "Персиковое дерево", "Şeftali ahşap"),
    "Night": ("Gecə", "Ночь", "Gece"),
    "Cream": ("Krem", "Крем", "Krem"),
    "Sky": ("Səma", "Небо", "Gökyüzü"),
    "Lavender": ("Lavanda", "Лаванда", "Lavanta"),
    "Sunset": ("Gün batımı", "Закат", "Gün batımı"),
    "Splash": ("Sıçrayış", "Брызги", "Sıçrama"),
    "Stars": ("Ulduzlar", "Звёзды", "Yıldızlar"),
    "Petals": ("Ləçəklər", "Лепестки", "Yapraklar"),

    # ---- pebble names (levels 1..10)
    "Dewdrop": ("Şeh damlası", "Росинка", "Çiy damlası"),
    "Pip": ("Toxumcuq", "Зёрнышко", "Çekirdek"),
    "Gumdrop": ("Jele konfet", "Мармеладка", "Jöle şeker"),
    "Sprout": ("Cücərti", "Росток", "Filiz"),
    "Lagoon": ("Laqun", "Лагуна", "Lagün"),
    "Skyball": ("Səma topu", "Небесный шар", "Gök topu"),
    "Iris": ("Süsən", "Ирис", "Süsen"),
    "Plum": ("Gavalı", "Слива", "Erik"),
    "Ruby Jelly": ("Yaqut jele", "Рубиновое желе", "Yakut jöle"),
    "Moonpebble": ("Ay daşı", "Лунный камешек", "Ay taşı"),
}

# Native names of the languages, shown in Settings (never translated).
LANGUAGE_NAMES = {"en": "English", "az": "Azərbaycan", "ru": "Русский", "tr": "Türkçe"}


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_dir = os.path.join(root, "data", "i18n")
    os.makedirs(out_dir, exist_ok=True)
    path = os.path.join(out_dir, "strings.csv")
    with open(path, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["keys"] + LANGS)
        for key, (az, ru, tr) in T.items():
            for val in (az, ru, tr):
                assert key.count("%") == val.count("%"), f"placeholder mismatch: {key!r} -> {val!r}"
            w.writerow([key, key, az, ru, tr])
    print(f"wrote {len(T)} strings x {len(LANGS)} languages to {path}")


if __name__ == "__main__":
    main()
