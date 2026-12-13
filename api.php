<?php
declare(strict_types=1);

// Tüm API yanıtlarını UTF-8 JSON olarak döndür
header('Content-Type: application/json; charset=utf-8');
require_once 'db.php';

// URL'den işlem türünü, istek gövdesinden JSON verisini oku
$islem = $_GET['islem'] ?? '';
$veri  = json_decode(file_get_contents('php://input') ?: '{}', true) ?? [];

// Belirtilen HTTP durum koduyla JSON yanıtı gönderip çalışmayı sonlandırır
function yanit(array $payload, int $kod = 200): never
{
    http_response_code($kod);
    echo json_encode($payload, JSON_UNESCAPED_UNICODE);
    exit;
}

// PostgreSQL SQLSTATE hata kodlarını mesajlara çevirir
function pgHataMesaji(PDOException $e): string
{
    $kod = (string)$e->getCode();
    $msg = $e->getMessage();

    // P0001: Veritabanı fonksiyonu veya trigger içinden RAISE EXCEPTION ile fırlatılan özel hata
    if ($kod === 'P0001' && preg_match('/ERROR:\s*(.+?)(?:\n|CONTEXT:|$)/s', $msg, $m)) {
        return trim($m[1]);
    }

    // UNIQUE kısıtı ihlali
    if ($kod === '23505') {
        if (str_contains($msg, 'tc_no'))  return 'Bu TC kimlik numarası zaten kayıtlı.';
        if (str_contains($msg, 'eposta')) return 'Bu e-posta adresi zaten kayıtlı.';
        if (str_contains($msg, 'plaka'))  return 'Bu plaka zaten kayıtlı.';
        if (str_contains($msg, 'kod'))    return 'Bu güzergâh kodu zaten kayıtlı.';
        return 'Bu kayıt zaten mevcut.';
    }
    // FOREIGN KEY bağımlılığı nedeniyle silme/güncelleme engeli
    if ($kod === '23503') {
        return 'Bu kayda bağlı başka işlemler (bilet, rezervasyon veya sefer) bulunduğu için silinemez.';
    }
    // CHECK kısıtı ihlali
    if ($kod === '23514') {
        if (str_contains($msg, 'chk_sefer_zaman')) return 'Varış zamanı, kalkış zamanından sonra olmalıdır.';
        return 'Girilen değerler geçerli kurallara uygun değil.';
    }
    // Geçersiz tip veya tarih/saat formatı
    if ($kod === '22P02' || $kod === '22007') {
        return 'Girilen veri formatı geçersiz. Lütfen alanları kontrol edin.';
    }

    return 'İşlem sırasında beklenmeyen bir hata oluştu.';
}

// Şehrin ilk terminal ID'sini döndürür; yoksa varsayılan bir terminal oluşturur
function sehirTerminaliGetirVeyaOlustur(PDO $pdo, int $sehirId): int
{
    $st = $pdo->prepare('SELECT terminal_id FROM terminal WHERE sehir_id = :id ORDER BY terminal_id LIMIT 1');
    $st->execute([':id' => $sehirId]);
    $tid = $st->fetchColumn();
    if ($tid !== false) {
        return (int)$tid;
    }

    // Terminal yoksa şehir adını kontrol edip otomatik terminal kaydı aç
    $stSehir = $pdo->prepare('SELECT ad FROM sehir WHERE sehir_id = :id');
    $stSehir->execute([':id' => $sehirId]);
    $sehirAd = $stSehir->fetchColumn();
    if ($sehirAd === false) {
        yanit(['ok' => false, 'hata' => 'Seçilen şehir bulunamadı.'], 400);
    }

    $stEkle = $pdo->prepare('INSERT INTO terminal (sehir_id, adres) VALUES (:sid, :adres) RETURNING terminal_id');
    $stEkle->execute([
        ':sid'   => $sehirId,
        ':adres' => $sehirAd . ' Şehirlerarası Otobüs Terminali',
    ]);
    return (int)$stEkle->fetchColumn();
}

try {
    switch ($islem) {
        // --- ŞEHİRLER  ---
        case 'sehirler':
            $satirlar = $pdo->query('SELECT sehir_id, ad FROM sehir ORDER BY sehir_id ASC')->fetchAll();
            yanit(['ok' => true, 'veri' => $satirlar]);

        // --- SEFER ARAMA ---
        case 'sefer_ara':
            $kalkis = !empty($_GET['kalkis']) ? (int)$_GET['kalkis'] : null;
            $varis  = !empty($_GET['varis'])  ? (int)$_GET['varis']  : null;
            $tarih  = !empty($_GET['tarih'])  ? $_GET['tarih']       : null;

            $stmt = $pdo->prepare('SELECT * FROM sefer_ara(CAST(:k AS INT), CAST(:v AS INT), CAST(:t AS DATE))');
            $stmt->execute([
                ':k' => $kalkis,
                ':v' => $varis,
                ':t' => $tarih,
            ]);
            yanit(['ok' => true, 'veri' => $stmt->fetchAll()]);

        // --- KOLTUKLAR VE BİLET OLUŞTURMA ---
        // Seçilen seferin özetini, boş koltukları, tüm koltuk düzenini, yolcu ve gişe listesini döner
        case 'sefer_detay':
            $seferId = (int)($_GET['sefer_id'] ?? 0);

            $stSefer = $pdo->prepare(
                'SELECT s.*, g.kod, g.ad AS guzergah_ad, o.plaka, om.marka, om.model
                 FROM sefer s
                 JOIN guzergah g ON g.guzergah_id = s.guzergah_id
                 JOIN otobus o ON o.otobus_id = s.otobus_id
                 JOIN otobus_modeli om ON om.model_id = o.model_id
                 WHERE s.sefer_id = :id'
            );
            $stSefer->execute([':id' => $seferId]);
            $sefer = $stSefer->fetch();
            if (!$sefer) {
                yanit(['ok' => false, 'hata' => 'Sefer bulunamadı.'], 404);
            }

            // Yan koltuk cinsiyeti bilgisiyle boş koltukları çek
            $stBos = $pdo->prepare('SELECT * FROM bos_koltuklari_listele(CAST(:id AS INT))');
            $stBos->execute([':id' => $seferId]);
            $bosKoltuklar = $stBos->fetchAll();

            // Otobüs modelindeki tüm koltukları, iptal edilmemiş aktif bilet ve yolcu bilgileriyle getir
            $stTum = $pdo->prepare(
                "SELECT k.koltuk_id, k.koltuk_no, k.sira_no, k.blok, k.konum,
                        b.bilet_id, b.rezervasyon_id, b.durum AS bilet_durum, b.fiyat,
                        ki.ad AS yolcu_ad, ki.soyad AS yolcu_soyad,
                        ki.telefon AS yolcu_telefon, ki.eposta AS yolcu_eposta,
                        y.cinsiyet AS yolcu_cinsiyet
                 FROM sefer s
                 JOIN otobus o ON o.otobus_id = s.otobus_id
                 JOIN koltuk k ON k.model_id = o.model_id
                 LEFT JOIN bilet b ON b.sefer_id = s.sefer_id
                                  AND b.koltuk_id = k.koltuk_id
                                  AND b.durum <> 'IPTAL'
                 LEFT JOIN yolcu y ON y.kisi_id = b.yolcu_id
                 LEFT JOIN kisi ki ON ki.kisi_id = y.kisi_id
                 WHERE s.sefer_id = :id
                 ORDER BY k.sira_no ASC, k.koltuk_no ASC"
            );
            $stTum->execute([':id' => $seferId]);

            $yolcular = $pdo->query(
                'SELECT y.kisi_id, k.ad, k.soyad, y.cinsiyet
                 FROM yolcu y JOIN kisi k ON k.kisi_id = y.kisi_id
                 ORDER BY k.ad, k.soyad'
            )->fetchAll();

            $gorevliler = $pdo->query(
                'SELECT g.personel_id, k.ad, k.soyad
                 FROM gise_gorevlisi g JOIN kisi k ON k.kisi_id = g.personel_id
                 ORDER BY k.ad, k.soyad'
            )->fetchAll();

            yanit([
                'ok'            => true,
                'sefer'         => $sefer,
                'koltuklar'     => $bosKoltuklar,
                'tum_koltuklar' => $stTum->fetchAll(),
                'yolcular'      => $yolcular,
                'gorevliler'    => $gorevliler,
            ]);

        // Rezervasyon ve bilet oluşturur (görevli boşsa online satış)
        case 'bilet_olustur':
            $giseId = !empty($veri['gise_gorevlisi_id']) ? (int)$veri['gise_gorevlisi_id'] : null;
            $stmt = $pdo->prepare(
                'SELECT * FROM rezervasyon_ve_bilet_olustur(
                    CAST(:yolcu AS INT),
                    CAST(:sefer AS INT),
                    CAST(:koltuk AS INT),
                    CAST(:gise AS INT)
                )'
            );
            $stmt->execute([
                ':yolcu'  => (int)($veri['yolcu_id'] ?? 0),
                ':sefer'  => (int)($veri['sefer_id'] ?? 0),
                ':koltuk' => (int)($veri['koltuk_id'] ?? 0),
                ':gise'   => $giseId,
            ]);
            yanit(['ok' => true, 'veri' => $stmt->fetch()]);

        // --- BİLETLER & İPTAL ---
        // Tüm biletleri yolcu, sefer, koltuk ve varsa iptal/iade bilgileriyle listeler
        case 'biletler':
            $satirlar = $pdo->query(
                "SELECT b.bilet_id, b.rezervasyon_id, b.durum, b.fiyat,
                        k.ad || ' ' || k.soyad AS yolcu_ad, y.cinsiyet,
                        g.kod AS guzergah_kod, s.kalkis_zamani,
                        kl.koltuk_no,
                        bi.iptal_zamani, bi.iade_tutari, bi.neden
                 FROM bilet b
                 JOIN kisi k ON k.kisi_id = b.yolcu_id
                 JOIN yolcu y ON y.kisi_id = b.yolcu_id
                 JOIN sefer s ON s.sefer_id = b.sefer_id
                 JOIN guzergah g ON g.guzergah_id = s.guzergah_id
                 JOIN koltuk kl ON kl.koltuk_id = b.koltuk_id
                 LEFT JOIN bilet_iptal bi ON bi.bilet_id = b.bilet_id
                 ORDER BY b.bilet_id DESC"
            )->fetchAll();
            yanit(['ok' => true, 'veri' => $satirlar]);

        // Bileti iptal edip iade oranını ve tutarını döner
        case 'bilet_iptal':
            $stmt = $pdo->prepare('SELECT * FROM bilet_iptal_et(CAST(:id AS INT), CAST(:neden AS TEXT))');
            $stmt->execute([
                ':id'    => (int)($veri['bilet_id'] ?? 0),
                ':neden' => trim((string)($veri['neden'] ?? '')),
            ]);
            yanit(['ok' => true, 'veri' => $stmt->fetch()]);

        // --- SEFER YÖNETİM ---
        // Yönetim ekranı için güzergâh, otobüs ve sefer listelerini getirir
        case 'yonetim_seferler':
            yanit([
                'ok'          => true,
                'guzergahlar' => $pdo->query('SELECT guzergah_id, kod, ad FROM guzergah ORDER BY kod')->fetchAll(),
                'otobusler'   => $pdo->query('SELECT otobus_id, plaka, durum FROM otobus ORDER BY plaka')->fetchAll(),
                'seferler'    => $pdo->query(
                    'SELECT s.*, g.kod AS guzergah_kod, o.plaka
                     FROM sefer s
                     JOIN guzergah g ON g.guzergah_id = s.guzergah_id
                     JOIN otobus o ON o.otobus_id = s.otobus_id
                     ORDER BY s.sefer_id DESC'
                )->fetchAll(),
            ]);

        // Yeni sefer ekler
        case 'sefer_ekle':
            $stmt = $pdo->prepare(
                'INSERT INTO sefer (guzergah_id, otobus_id, kalkis_zamani, varis_zamani, durum, ucret)
                 VALUES (:g, :o, :k, :v, :d, :u)'
            );
            $stmt->execute([
                ':g' => (int)$veri['guzergah_id'],
                ':o' => (int)$veri['otobus_id'],
                ':k' => str_replace('T', ' ', (string)$veri['kalkis_zamani']),
                ':v' => str_replace('T', ' ', (string)$veri['varis_zamani']),
                ':d' => $veri['durum'],
                ':u' => (float)$veri['ucret'],
            ]);
            yanit(['ok' => true, 'mesaj' => 'Yeni sefer eklendi.']);

        // Mevcut seferi günceller
        case 'sefer_guncelle':
            $stmt = $pdo->prepare(
                'UPDATE sefer
                 SET guzergah_id = :g, otobus_id = :o, kalkis_zamani = :k,
                     varis_zamani = :v, durum = :d, ucret = :u
                 WHERE sefer_id = :id'
            );
            $stmt->execute([
                ':g'  => (int)$veri['guzergah_id'],
                ':o'  => (int)$veri['otobus_id'],
                ':k'  => str_replace('T', ' ', (string)$veri['kalkis_zamani']),
                ':v'  => str_replace('T', ' ', (string)$veri['varis_zamani']),
                ':d'  => $veri['durum'],
                ':u'  => (float)$veri['ucret'],
                ':id' => (int)$veri['sefer_id'],
            ]);
            yanit(['ok' => true, 'mesaj' => 'Sefer güncellendi.']);

        // Seferi siler 
        case 'sefer_sil':
            $stmt = $pdo->prepare('DELETE FROM sefer WHERE sefer_id = :id');
            $stmt->execute([':id' => (int)$veri['sefer_id']]);
            yanit(['ok' => true, 'mesaj' => 'Sefer silindi.']);

        // --- YÖNETİM: GÜZERGÂH YÖNETİM ---
        // Güzergâhları durak özeti, durak sayısı ve toplam süreyle birlikte listeler
        case 'yonetim_guzergahlar':
            $guzergahlar = $pdo->query(
                "SELECT g.guzergah_id, g.kod, g.ad,
                        COALESCE(
                            (SELECT ARRAY_TO_JSON(ARRAY_AGG(s.sehir_id ORDER BY gd.sira_no))
                             FROM guzergah_durak gd
                             JOIN terminal t ON t.terminal_id = gd.terminal_id
                             JOIN sehir s ON s.sehir_id = t.sehir_id
                             WHERE gd.guzergah_id = g.guzergah_id),
                            '[]'::json
                        ) AS durak_sehir_ids,
                        COALESCE(
                            (SELECT STRING_AGG(s.ad, ' → ' ORDER BY gd.sira_no)
                             FROM guzergah_durak gd
                             JOIN terminal t ON t.terminal_id = gd.terminal_id
                             JOIN sehir s ON s.sehir_id = t.sehir_id
                             WHERE gd.guzergah_id = g.guzergah_id),
                            '-'
                        ) AS durak_ozet,
                        COALESCE(
                            (SELECT MAX(gd.varis_suresi)
                             FROM guzergah_durak gd
                             WHERE gd.guzergah_id = g.guzergah_id),
                            0
                        ) AS toplam_sure,
                        (SELECT COUNT(*) FROM guzergah_durak gd WHERE gd.guzergah_id = g.guzergah_id) AS durak_sayisi
                 FROM guzergah g
                 ORDER BY g.guzergah_id DESC"
            )->fetchAll();

            // Sıralı durak şehir ID'lerini forma doldurulabilmesi için kalkış, ara ve varış olarak ayrıştır
            foreach ($guzergahlar as &$g) {
                $ids = json_decode((string)$g['durak_sehir_ids'], true) ?: [];
                $n   = count($ids);
                $g['kalkis_sehir_id'] = $n >= 1 ? $ids[0] : null;
                $g['varis_sehir_id']  = $n >= 2 ? $ids[$n - 1] : null;
                $aralar               = $n > 2 ? array_slice($ids, 1, $n - 2) : [];
                $g['ara_sehir_1_id']  = $aralar[0] ?? null;
                $g['ara_sehir_2_id']  = $aralar[1] ?? null;
                unset($g['durak_sehir_ids']);
            }
            unset($g);

            yanit([
                'ok'          => true,
                'sehirler'    => $pdo->query('SELECT sehir_id, ad FROM sehir ORDER BY sehir_id ASC')->fetchAll(),
                'guzergahlar' => $guzergahlar,
            ]);

        // Güzergâhı ve duraklarını tek transaction içinde ekler veya günceller
        case 'guzergah_ekle':
        case 'guzergah_guncelle':
            $guncelle = ($islem === 'guzergah_guncelle');
            $gid      = (int)($veri['guzergah_id'] ?? 0);
            $kod      = strtoupper(trim((string)($veri['kod'] ?? '')));
            $ad       = trim((string)($veri['ad'] ?? ''));
            $kalkisS  = (int)($veri['kalkis_sehir_id'] ?? 0);
            $ara1     = !empty($veri['ara_sehir_1_id']) ? (int)$veri['ara_sehir_1_id'] : null;
            $ara2     = !empty($veri['ara_sehir_2_id']) ? (int)$veri['ara_sehir_2_id'] : null;
            $varisS   = (int)($veri['varis_sehir_id'] ?? 0);
            $sure     = (int)($veri['toplam_sure'] ?? 0);

            if ($kalkisS <= 0 || $varisS <= 0) {
                yanit(['ok' => false, 'hata' => 'Kalkış ve varış şehirleri seçilmelidir.'], 400);
            }

            // Seçilen şehirleri durak sırasına göre diz ve tekrar eden şehir kontrolü yap
            $duraklar = [$kalkisS];
            if ($ara1 !== null) $duraklar[] = $ara1;
            if ($ara2 !== null) $duraklar[] = $ara2;
            $duraklar[] = $varisS;

            if (count($duraklar) !== count(array_unique($duraklar))) {
                yanit(['ok' => false, 'hata' => 'Kalkış, ara duraklar ve varış şehirleri birbirinden farklı olmalıdır.'], 400);
            }
            if ($sure <= 0) {
                yanit(['ok' => false, 'hata' => 'Toplam yolculuk süresi 0 dakikadan büyük olmalıdır.'], 400);
            }

            $pdo->beginTransaction();
            if ($guncelle) {
                // Güncellemede durakları temizleyip yeni sırayla yeniden oluştur
                $pdo->prepare('UPDATE guzergah SET kod = :kod, ad = :ad WHERE guzergah_id = :id')
                    ->execute([':kod' => $kod, ':ad' => $ad, ':id' => $gid]);
                $pdo->prepare('DELETE FROM guzergah_durak WHERE guzergah_id = :id')
                    ->execute([':id' => $gid]);
            } else {
                $stG = $pdo->prepare('INSERT INTO guzergah (kod, ad) VALUES (:kod, :ad) RETURNING guzergah_id');
                $stG->execute([':kod' => $kod, ':ad' => $ad]);
                $gid = (int)$stG->fetchColumn();
            }

            $stDurak = $pdo->prepare(
                'INSERT INTO guzergah_durak (guzergah_id, terminal_id, sira_no, varis_suresi)
                 VALUES (:gid, :tid, :sira, :sure)'
            );
            $toplamDurak = count($duraklar);
            // İlk durak 0 dk, son durak toplam süre, ara duraklar orantılı dakika alacak şekilde kaydet
            foreach ($duraklar as $i => $sehirId) {
                $varisSuresi = $i === 0
                    ? 0
                    : ($i === $toplamDurak - 1 ? $sure : (int)round(($sure * $i) / ($toplamDurak - 1)));
                $stDurak->execute([
                    ':gid'  => $gid,
                    ':tid'  => sehirTerminaliGetirVeyaOlustur($pdo, $sehirId),
                    ':sira' => $i + 1,
                    ':sure' => $varisSuresi,
                ]);
            }

            $pdo->commit();
            yanit(['ok' => true, 'mesaj' => $guncelle ? 'Güzergâh güncellendi.' : 'Yeni güzergâh eklendi.']);

        // Güzergâhı siler
        case 'guzergah_sil':
            $stmt = $pdo->prepare('DELETE FROM guzergah WHERE guzergah_id = :id');
            $stmt->execute([':id' => (int)$veri['guzergah_id']]);
            yanit(['ok' => true, 'mesaj' => 'Güzergâh silindi.']);

        // --- OTOBÜS YÖNETİM ---
        // Otobüs modellerini ve kayıtlı otobüsleri getirir
        case 'yonetim_otobusler':
            yanit([
                'ok'        => true,
                'modeller'  => $pdo->query('SELECT model_id, marka, model, koltuk_sayisi FROM otobus_modeli ORDER BY model_id')->fetchAll(),
                'otobusler' => $pdo->query(
                    'SELECT o.*, om.marka, om.model, om.koltuk_sayisi
                     FROM otobus o
                     JOIN otobus_modeli om ON om.model_id = o.model_id
                     ORDER BY o.otobus_id DESC'
                )->fetchAll(),
            ]);

        // Yeni otobüs kaydı ekler
        case 'otobus_ekle':
            $stmt = $pdo->prepare(
                'INSERT INTO otobus (model_id, plaka, yil, durum)
                 VALUES (:m, :p, :y, :d)'
            );
            $stmt->execute([
                ':m' => (int)$veri['model_id'],
                ':p' => strtoupper(trim((string)$veri['plaka'])),
                ':y' => (int)$veri['yil'],
                ':d' => $veri['durum'],
            ]);
            yanit(['ok' => true, 'mesaj' => 'Yeni otobüs eklendi.']);

        // Otobüs bilgilerini günceller
        case 'otobus_guncelle':
            $stmt = $pdo->prepare(
                'UPDATE otobus
                 SET model_id = :m, plaka = :p, yil = :y, durum = :d
                 WHERE otobus_id = :id'
            );
            $stmt->execute([
                ':m'  => (int)$veri['model_id'],
                ':p'  => strtoupper(trim((string)$veri['plaka'])),
                ':y'  => (int)$veri['yil'],
                ':d'  => $veri['durum'],
                ':id' => (int)$veri['otobus_id'],
            ]);
            yanit(['ok' => true, 'mesaj' => 'Otobüs güncellendi.']);

        // Otobüsü siler
        case 'otobus_sil':
            $stmt = $pdo->prepare('DELETE FROM otobus WHERE otobus_id = :id');
            $stmt->execute([':id' => (int)$veri['otobus_id']]);
            yanit(['ok' => true, 'mesaj' => 'Otobüs silindi.']);

        // --- YOLCU YÖNETİM ---
        // Yolcuları kisi temel bilgileriyle birleştirerek listeler
        case 'yonetim_yolcular':
            $satirlar = $pdo->query(
                'SELECT k.*, y.cinsiyet, y.dogum_tarihi
                 FROM yolcu y JOIN kisi k ON k.kisi_id = y.kisi_id
                 ORDER BY k.kisi_id DESC'
            )->fetchAll();
            yanit(['ok' => true, 'veri' => $satirlar]);

        // Kişi ve yolcu tablolarına transaction içinde yeni kayıt ekler
        case 'yolcu_ekle':
            $pdo->beginTransaction();
            $stKisi = $pdo->prepare(
                'INSERT INTO kisi (tc_no, ad, soyad, eposta, telefon)
                 VALUES (:tc, :ad, :soyad, :eposta, :tel) RETURNING kisi_id'
            );
            $stKisi->execute([
                ':tc'     => trim((string)$veri['tc_no']),
                ':ad'     => trim((string)$veri['ad']),
                ':soyad'  => trim((string)$veri['soyad']),
                ':eposta' => trim((string)$veri['eposta']),
                ':tel'    => trim((string)$veri['telefon']),
            ]);
            $yeniId = (int)$stKisi->fetchColumn();

            $pdo->prepare('INSERT INTO yolcu (kisi_id, cinsiyet, dogum_tarihi) VALUES (:id, :c, :dt)')
                ->execute([':id' => $yeniId, ':c' => $veri['cinsiyet'], ':dt' => $veri['dogum_tarihi']]);
            $pdo->commit();
            yanit(['ok' => true, 'mesaj' => 'Yeni yolcu eklendi.']);

        // Kişi ve yolcu bilgilerini transaction içinde günceller
        case 'yolcu_guncelle':
            $pdo->beginTransaction();
            $id = (int)$veri['kisi_id'];
            $pdo->prepare(
                'UPDATE kisi SET tc_no = :tc, ad = :ad, soyad = :soyad, eposta = :eposta, telefon = :tel WHERE kisi_id = :id'
            )->execute([
                ':tc'     => trim((string)$veri['tc_no']),
                ':ad'     => trim((string)$veri['ad']),
                ':soyad'  => trim((string)$veri['soyad']),
                ':eposta' => trim((string)$veri['eposta']),
                ':tel'    => trim((string)$veri['telefon']),
                ':id'     => $id,
            ]);
            $pdo->prepare('UPDATE yolcu SET cinsiyet = :c, dogum_tarihi = :dt WHERE kisi_id = :id')
                ->execute([':c' => $veri['cinsiyet'], ':dt' => $veri['dogum_tarihi'], ':id' => $id]);
            $pdo->commit();
            yanit(['ok' => true, 'mesaj' => 'Yolcu güncellendi.']);

        // Yolcuyu kisi tablosundan siler
        case 'yolcu_sil':
            $stmt = $pdo->prepare('DELETE FROM kisi WHERE kisi_id = :id');
            $stmt->execute([':id' => (int)$veri['kisi_id']]);
            yanit(['ok' => true, 'mesaj' => 'Yolcu silindi.']);

        default:
            yanit(['ok' => false, 'hata' => 'Geçersiz işlem.'], 400);
    }
} catch (PDOException $e) {
    // Hata durumunda açık transaction varsa geri al ve hata mesajı döndür
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }
    yanit(['ok' => false, 'hata' => pgHataMesaji($e)], 400);
}