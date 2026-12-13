BEGIN;

TRUNCATE TABLE
    BILET_IPTAL,
    BILET,
    ODEME,
    REZERVASYON,
    SEFER_PERSONEL,
    SEFER,
    KOLTUK,
    OTOBUS,
    OTOBUS_MODELI,
    GUZERGAH_DURAK,
    GUZERGAH,
    GISE_GOREVLISI,
    TERMINAL,
    SEHIR,
    MUAVIN,
    SOFOR,
    PERSONEL,
    YOLCU,
    KISI
RESTART IDENTITY CASCADE;

INSERT INTO KISI (kisi_id, tc_no, ad, soyad, eposta, telefon) VALUES
(1,  '10000000001', 'Ahmet',   'Yılmaz',    'ahmet.yilmaz@ornek.com',    '05321000001'),
(2,  '10000000002', 'Hasan',   'Çelik',     'hasan.celik@ornek.com',     '05321000002'),
(3,  '10000000003', 'Mustafa', 'Koç',       'mustafa.koc@ornek.com',     '05321000003'),
(4,  '10000000004', 'İbrahim', 'Arslan',    'ibrahim.arslan@ornek.com',  '05321000004'),
(5,  '10000000005', 'Kemal',   'Doğan',     'kemal.dogan@ornek.com',     '05321000005'),
(6,  '10000000006', 'Mehmet',  'Demir',     'mehmet.demir@ornek.com',    '05321000006'),
(7,  '10000000007', 'Yusuf',   'Kurt',      'yusuf.kurt@ornek.com',      '05321000007'),
(8,  '10000000008', 'Burak',   'Acar',      'burak.acar@ornek.com',      '05321000008'),
(9,  '10000000009', 'Furkan',  'Polat',     'furkan.polat@ornek.com',    '05321000009'),
(10, '10000000010', 'Oğuz',    'Aksoy',     'oguz.aksoy@ornek.com',      '05321000010'),
(11, '10000000011', 'Zeynep',  'Kaya',      'zeynep.kaya@ornek.com',     '05321000011'),
(12, '10000000012', 'Merve',   'Özkan',     'merve.ozkan@ornek.com',     '05321000012'),
(13, '10000000013', 'Selin',   'Yalçın',    'selin.yalcin@ornek.com',    '05321000013'),
(14, '10000000014', 'Ayşe',    'Şahin',     'ayse.sahin@ornek.com',      '05321000014'),
(15, '10000000015', 'Emre',    'Yıldız',    'emre.yildiz@ornek.com',     '05321000015'),
(16, '10000000016', 'Elif',    'Aydın',     'elif.aydin@ornek.com',      '05321000016'),
(17, '10000000017', 'Can',     'Öztürk',    'can.ozturk@ornek.com',      '05321000017'),
(18, '10000000018', 'Buse',    'Güneş',     'buse.gunes@ornek.com',      '05321000018'),
(19, '10000000019', 'Kerem',   'Güneş',     'kerem.gunes@ornek.com',     '05321000019'),
(20, '10000000020', 'Deniz',   'Karaca',    'deniz.karaca@ornek.com',    '05321000020'),
(21, '10000000021', 'Mert',    'Kılıç',     'mert.kilic@ornek.com',      '05321000021'),
(22, '10000000022', 'Ece',     'Taş',       'ece.tas@ornek.com',         '05321000022');

INSERT INTO YOLCU (kisi_id, cinsiyet, dogum_tarihi) VALUES
(1,  'E', '1985-04-12'),
(14, 'K', '1994-08-21'),
(15, 'E', '1991-02-15'),
(16, 'K', '1998-11-03'),
(17, 'E', '1996-06-30'),
(18, 'K', '1993-05-14'),
(19, 'E', '1992-09-19'),
(20, 'K', '1997-01-25'),
(21, 'E', '1989-12-08'),
(22, 'K', '2000-07-17');

INSERT INTO PERSONEL (kisi_id, unvan, ise_baslama_tarihi) VALUES
(1,  'Kıdemli Şoför',  '2019-03-01'),
(2,  'Şoför',          '2020-05-10'),
(3,  'Şoför',          '2021-01-15'),
(4,  'Şoför',          '2021-08-20'),
(5,  'Şoför',          '2022-04-01'),
(6,  'Kabin Muavini',  '2021-06-15'),
(7,  'Kabin Muavini',  '2022-02-01'),
(8,  'Kabin Muavini',  '2022-09-12'),
(9,  'Kabin Muavini',  '2023-03-05'),
(10, 'Kabin Muavini',  '2023-11-18'),
(11, 'Gişe Görevlisi', '2020-09-10'),
(12, 'Gişe Görevlisi', '2021-10-01'),
(13, 'Gişe Görevlisi', '2022-07-15');

INSERT INTO SOFOR (personel_id, ehliyet_sinifi) VALUES
(1, 'D'), (2, 'D'), (3, 'D'), (4, 'D'), (5, 'D');

INSERT INTO MUAVIN (personel_id) VALUES
(6), (7), (8), (9), (10);

INSERT INTO SEHIR (sehir_id, ad) VALUES
(1,  'Adana'),          (2,  'Adıyaman'),       (3,  'Afyonkarahisar'), (4,  'Ağrı'),
(5,  'Amasya'),         (6,  'Ankara'),         (7,  'Antalya'),        (8,  'Artvin'),
(9,  'Aydın'),          (10, 'Balıkesir'),      (11, 'Bilecik'),        (12, 'Bingöl'),
(13, 'Bitlis'),         (14, 'Bolu'),           (15, 'Burdur'),         (16, 'Bursa'),
(17, 'Çanakkale'),      (18, 'Çankırı'),        (19, 'Çorum'),          (20, 'Denizli'),
(21, 'Diyarbakır'),     (22, 'Edirne'),         (23, 'Elazığ'),         (24, 'Erzincan'),
(25, 'Erzurum'),        (26, 'Eskişehir'),      (27, 'Gaziantep'),      (28, 'Giresun'),
(29, 'Gümüşhane'),      (30, 'Hakkari'),        (31, 'Hatay'),          (32, 'Isparta'),
(33, 'Mersin'),         (34, 'İstanbul'),       (35, 'İzmir'),          (36, 'Kars'),
(37, 'Kastamonu'),      (38, 'Kayseri'),        (39, 'Kırklareli'),     (40, 'Kırşehir'),
(41, 'Kocaeli'),        (42, 'Konya'),          (43, 'Kütahya'),        (44, 'Malatya'),
(45, 'Manisa'),         (46, 'Kahramanmaraş'),  (47, 'Mardin'),         (48, 'Muğla'),
(49, 'Muş'),            (50, 'Nevşehir'),       (51, 'Niğde'),          (52, 'Ordu'),
(53, 'Rize'),           (54, 'Sakarya'),        (55, 'Samsun'),         (56, 'Siirt'),
(57, 'Sinop'),          (58, 'Sivas'),          (59, 'Tekirdağ'),       (60, 'Tokat'),
(61, 'Trabzon'),        (62, 'Tunceli'),        (63, 'Şanlıurfa'),      (64, 'Uşak'),
(65, 'Van'),            (66, 'Yozgat'),         (67, 'Zonguldak'),      (68, 'Aksaray'),
(69, 'Bayburt'),        (70, 'Karaman'),        (71, 'Kırıkkale'),      (72, 'Batman'),
(73, 'Şırnak'),         (74, 'Bartın'),         (75, 'Ardahan'),        (76, 'Iğdır'),
(77, 'Yalova'),         (78, 'Karabük'),        (79, 'Kilis'),          (80, 'Osmaniye'),
(81, 'Düzce');

INSERT INTO TERMINAL (terminal_id, sehir_id, adres) VALUES
(1,  34, 'Altıntepsi Mah. Büyük İstanbul Otogarı, Bayrampaşa / İstanbul'),
(2,  41, 'Yahya Kaptan Mah. İzmit Şehirlerarası Otobüs Terminali, İzmit / Kocaeli'),
(3,  54, 'Hanlıköy Mah. Sakarya Büyükşehir Terminali, Arifiye / Sakarya'),
(4,  14, 'Sağlık Mah. Bolu Şehirlerarası Otobüs Terminali, Merkez / Bolu'),
(5,  6,  'Beştepe Mah. AŞTİ, Yenimahalle / Ankara'),
(6,  16, 'Alaşarköy Mah. Bursa Şehirlerarası Otobüs Terminali, Osmangazi / Bursa'),
(7,  10, 'Gündoğan Mah. Balıkesir Otogarı, Altıeylül / Balıkesir'),
(8,  35, 'Karacaoğlan Mah. İZOTAŞ, Bornova / İzmir'),
(9,  26, 'Çamlıca Mah. Eskişehir Şehirlerarası Otobüs Terminali, Tepebaşı / Eskişehir'),
(10, 7,  'Yenidoğan Mah. Antalya Büyükşehir Otogarı, Kepez / Antalya'),
(11, 42, 'Yazır Mah. Konya Şehirlerarası Otobüs Terminali, Selçuklu / Konya'),
(12, 55, 'İlkadım Yusuf Ziya Yılmaz Otogarı, İlkadım / Samsun'),
(13, 61, 'Sanayi Mah. Trabzon Şehirlerarası Otobüs Terminali, Ortahisar / Trabzon'),
(14, 1,  'Fevzipaşa Mah. Adana Merkez Otogarı, Seyhan / Adana');

INSERT INTO GISE_GOREVLISI (personel_id, terminal_id) VALUES
(11, 1),
(12, 5),
(13, 3);

INSERT INTO GUZERGAH (guzergah_id, kod, ad) VALUES
(1,  'IST-ANK', 'İstanbul - Sakarya - Bolu - Ankara'),
(2,  'ANK-IST', 'Ankara - Bolu - Sakarya - İstanbul'),
(3,  'IST-IZM', 'İstanbul - Bursa - Balıkesir - İzmir'),
(4,  'IZM-IST', 'İzmir - Balıkesir - Bursa - İstanbul'),
(5,  'IST-SAK', 'İstanbul - Kocaeli - Sakarya'),
(6,  'SAK-ANK', 'Sakarya - Bolu - Ankara'),
(7,  'IST-ANT', 'İstanbul - Bursa - Eskişehir - Antalya'),
(8,  'ANK-IZM', 'Ankara - Eskişehir - İzmir'),
(9,  'IST-TRB', 'İstanbul - Sakarya - Samsun - Trabzon'),
(10, 'ANK-ADA', 'Ankara - Konya - Adana');

INSERT INTO GUZERGAH_DURAK (guzergah_id, terminal_id, sira_no, varis_suresi) VALUES
(1, 1, 1, 0),   (1, 3, 2, 135), (1, 4, 3, 210), (1, 5, 4, 330),
(2, 5, 1, 0),   (2, 4, 2, 120), (2, 3, 3, 195), (2, 1, 4, 330),
(3, 1, 1, 0),   (3, 6, 2, 120), (3, 7, 3, 240), (3, 8, 4, 360),
(4, 8, 1, 0),   (4, 7, 2, 120), (4, 6, 3, 240), (4, 1, 4, 360),
(5, 1, 1, 0),   (5, 2, 2, 90),  (5, 3, 3, 135),
(6, 3, 1, 0),   (6, 4, 2, 80),  (6, 5, 3, 210),
(7, 1, 1, 0),   (7, 6, 2, 120), (7, 9, 3, 260), (7, 10, 4, 600),
(8, 5, 1, 0),   (8, 9, 2, 180), (8, 8, 3, 420),
(9, 1, 1, 0),   (9, 3, 2, 135), (9, 12, 3, 540), (9, 13, 4, 840),
(10, 5, 1, 0),  (10, 11, 2, 180), (10, 14, 3, 420);

INSERT INTO OTOBUS_MODELI (model_id, marka, model, koltuk_sayisi) VALUES
(1, 'Mercedes-Benz', 'Travego 16 SHD (2+2)', 42),
(2, 'Setra',         'S 516 HD (2+1)',       34),
(3, 'Neoplan',       'Tourliner (2+1)',      28);

INSERT INTO OTOBUS (otobus_id, model_id, plaka, yil, durum) VALUES
(1, 1, '34 IST 001', 2024, 'AKTIF'),
(2, 2, '06 ANK 002', 2024, 'AKTIF'),
(3, 2, '35 IZM 003', 2023, 'AKTIF'),
(4, 1, '54 SAK 004', 2023, 'AKTIF'),
(5, 3, '16 BRS 005', 2025, 'AKTIF');

INSERT INTO KOLTUK (model_id, koltuk_no, sira_no, blok, konum)
SELECT 1, s || harf, s, blok, konum
FROM generate_series(1, 11) AS s
CROSS JOIN (VALUES
    ('A', 'SOL', 'PENCERE'),
    ('B', 'SOL', 'KORIDOR'),
    ('C', 'SAG', 'KORIDOR'),
    ('D', 'SAG', 'PENCERE')
) AS t(harf, blok, konum)
WHERE NOT (s = 6 AND blok = 'SAG')
ORDER BY s, harf;

INSERT INTO KOLTUK (model_id, koltuk_no, sira_no, blok, konum)
SELECT 2, s || harf, s, blok, konum
FROM generate_series(1, 12) AS s
CROSS JOIN (VALUES
    ('A', 'SOL', 'PENCERE'),
    ('C', 'SAG', 'KORIDOR'),
    ('D', 'SAG', 'PENCERE')
) AS t(harf, blok, konum)
WHERE NOT (s = 7 AND blok = 'SAG')
ORDER BY s, harf;

INSERT INTO KOLTUK (model_id, koltuk_no, sira_no, blok, konum)
SELECT 3, s || harf, s, blok, konum
FROM generate_series(1, 10) AS s
CROSS JOIN (VALUES
    ('A', 'SOL', 'PENCERE'),
    ('C', 'SAG', 'KORIDOR'),
    ('D', 'SAG', 'PENCERE')
) AS t(harf, blok, konum)
WHERE NOT (s = 6 AND blok = 'SAG')
ORDER BY s, harf;

INSERT INTO SEFER (sefer_id, guzergah_id, otobus_id, kalkis_zamani, varis_zamani, durum, ucret) VALUES
(1,  1,  1, '2026-12-14 08:00:00', '2026-12-14 13:30:00', 'PLANLANDI', 650.00),
(2,  2,  1, '2026-12-14 16:00:00', '2026-12-14 21:30:00', 'PLANLANDI', 650.00),
(3,  1,  1, '2026-12-16 09:00:00', '2026-12-16 14:30:00', 'PLANLANDI', 650.00),
(4,  2,  1, '2026-12-17 10:00:00', '2026-12-17 15:30:00', 'PLANLANDI', 650.00),
(5,  1,  1, '2026-12-19 08:30:00', '2026-12-19 14:00:00', 'PLANLANDI', 680.00),
(6,  2,  1, '2026-12-20 15:00:00', '2026-12-20 20:30:00', 'PLANLANDI', 680.00),
(7,  3,  2, '2026-12-14 09:30:00', '2026-12-14 15:30:00', 'PLANLANDI', 780.00),
(8,  4,  2, '2026-12-15 10:00:00', '2026-12-15 16:00:00', 'PLANLANDI', 780.00),
(9,  3,  2, '2026-12-17 09:00:00', '2026-12-17 15:00:00', 'PLANLANDI', 780.00),
(10, 4,  2, '2026-12-18 11:00:00', '2026-12-18 17:00:00', 'PLANLANDI', 780.00),
(11, 3,  2, '2026-12-20 09:00:00', '2026-12-20 15:00:00', 'PLANLANDI', 800.00),
(12, 7,  3, '2026-12-14 21:00:00', '2026-12-15 07:00:00', 'PLANLANDI', 950.00),
(13, 8,  3, '2026-12-16 11:00:00', '2026-12-16 18:00:00', 'PLANLANDI', 720.00),
(14, 7,  3, '2026-12-18 21:30:00', '2026-12-19 07:30:00', 'PLANLANDI', 950.00),
(15, 8,  3, '2026-12-20 13:00:00', '2026-12-20 20:00:00', 'PLANLANDI', 720.00),
(16, 5,  4, '2026-12-14 10:00:00', '2026-12-14 12:15:00', 'PLANLANDI', 280.00),
(17, 6,  4, '2026-12-15 08:30:00', '2026-12-15 12:00:00', 'PLANLANDI', 450.00),
(18, 5,  4, '2026-12-16 14:00:00', '2026-12-16 16:15:00', 'PLANLANDI', 280.00),
(19, 6,  4, '2026-12-18 09:00:00', '2026-12-18 12:30:00', 'PLANLANDI', 450.00),
(20, 5,  4, '2026-12-19 15:00:00', '2026-12-19 17:15:00', 'PLANLANDI', 280.00),
(21, 1,  4, '2026-12-20 09:00:00', '2026-12-20 14:30:00', 'PLANLANDI', 650.00),
(22, 9,  5, '2026-12-15 19:00:00', '2026-12-16 09:00:00', 'PLANLANDI', 1150.00),
(23, 10, 5, '2026-12-17 12:00:00', '2026-12-17 19:00:00', 'PLANLANDI', 700.00),
(24, 9,  5, '2026-12-19 19:30:00', '2026-12-20 09:30:00', 'PLANLANDI', 1150.00),
(25, 10, 5, '2026-12-17 20:00:00', '2026-12-18 03:00:00', 'IPTAL',     700.00);

INSERT INTO SEFER_PERSONEL (sefer_id, personel_id, rol)
SELECT s.sefer_id, s.otobus_id, 'SOFOR' FROM SEFER s WHERE s.durum <> 'IPTAL'
UNION ALL
SELECT s.sefer_id, s.otobus_id + 5, 'MUAVIN' FROM SEFER s WHERE s.durum <> 'IPTAL';

INSERT INTO REZERVASYON (rezervasyon_id, yolcu_id, gise_gorevlisi_id, tarih, durum) VALUES
(1,  14, 11,   '2026-12-13 10:00:00', 'ONAYLANDI'),
(2,  15, NULL, '2026-12-13 10:30:00', 'ONAYLANDI'),
(3,  16, NULL, '2026-12-13 11:00:00', 'IPTAL'),
(4,  17, NULL, '2026-12-13 11:30:00', 'BEKLEMEDE'),
(5,  18, 11,   '2026-12-13 12:00:00', 'ONAYLANDI'),
(6,  1,  11,   '2026-12-13 12:30:00', 'ONAYLANDI'),
(7,  20, NULL, '2026-12-13 13:00:00', 'ONAYLANDI'),
(8,  21, 12,   '2026-12-13 13:30:00', 'ONAYLANDI'),
(9,  14, 11,   '2026-12-13 14:00:00', 'ONAYLANDI'),
(10, 15, NULL, '2026-12-13 14:30:00', 'ONAYLANDI'),
(11, 22, NULL, '2026-12-13 15:00:00', 'BEKLEMEDE');

INSERT INTO ODEME (odeme_id, rezervasyon_id, tutar, odeme_zamani, yontem) VALUES
(1,  1,  650.00,  '2026-12-13 10:01:00', 'NAKIT'),
(2,  2,  350.00,  '2026-12-13 10:31:00', 'KREDI_KARTI'),
(3,  2,  300.00,  '2026-12-13 10:35:00', 'HAVALE'),
(4,  3,  650.00,  '2026-12-13 11:01:00', 'BANKA_KARTI'),
(5,  5,  1300.00, '2026-12-13 12:02:00', 'KREDI_KARTI'),
(6,  6,  780.00,  '2026-12-13 12:31:00', 'NAKIT'),
(7,  7,  780.00,  '2026-12-13 13:02:00', 'KREDI_KARTI'),
(8,  8,  780.00,  '2026-12-13 13:32:00', 'BANKA_KARTI'),
(9,  9,  650.00,  '2026-12-13 14:01:00', 'NAKIT'),
(10, 10, 650.00,  '2026-12-13 14:31:00', 'KREDI_KARTI');

INSERT INTO BILET (bilet_id, rezervasyon_id, sefer_id, koltuk_id, yolcu_id, durum, fiyat) VALUES
(1,  1,  1,  (SELECT koltuk_id FROM KOLTUK WHERE model_id = 1 AND koltuk_no = '1A'), 14, 'SATILDI', 650.00),
(2,  2,  1,  (SELECT koltuk_id FROM KOLTUK WHERE model_id = 1 AND koltuk_no = '1C'), 15, 'SATILDI', 650.00),
(3,  3,  1,  (SELECT koltuk_id FROM KOLTUK WHERE model_id = 1 AND koltuk_no = '2A'), 16, 'IPTAL',   650.00),
(4,  4,  1,  (SELECT koltuk_id FROM KOLTUK WHERE model_id = 1 AND koltuk_no = '2A'), 17, 'REZERVE', 650.00),
(5,  5,  1,  (SELECT koltuk_id FROM KOLTUK WHERE model_id = 1 AND koltuk_no = '3C'), 18, 'SATILDI', 650.00),
(6,  5,  1,  (SELECT koltuk_id FROM KOLTUK WHERE model_id = 1 AND koltuk_no = '3D'), 19, 'SATILDI', 650.00),
(7,  6,  7,  (SELECT koltuk_id FROM KOLTUK WHERE model_id = 2 AND koltuk_no = '1A'), 1,  'SATILDI', 780.00),
(8,  7,  7,  (SELECT koltuk_id FROM KOLTUK WHERE model_id = 2 AND koltuk_no = '1C'), 20, 'SATILDI', 780.00),
(9,  8,  7,  (SELECT koltuk_id FROM KOLTUK WHERE model_id = 2 AND koltuk_no = '2C'), 21, 'SATILDI', 780.00),
(10, 9,  21, (SELECT koltuk_id FROM KOLTUK WHERE model_id = 1 AND koltuk_no = '1A'), 14, 'SATILDI', 650.00),
(11, 10, 21, (SELECT koltuk_id FROM KOLTUK WHERE model_id = 1 AND koltuk_no = '1C'), 15, 'SATILDI', 650.00),
(12, 11, 21, (SELECT koltuk_id FROM KOLTUK WHERE model_id = 1 AND koltuk_no = '2C'), 22, 'REZERVE', 650.00);

INSERT INTO BILET_IPTAL (bilet_id, iptal_zamani, iade_tutari, neden) VALUES
(3, '2026-12-13 11:15:00', 650.00, 'Yolcu plan değişikliği nedeniyle iptal talep etti.');

SELECT setval(pg_get_serial_sequence('kisi', 'kisi_id'),               (SELECT MAX(kisi_id) FROM KISI));
SELECT setval(pg_get_serial_sequence('sehir', 'sehir_id'),             (SELECT MAX(sehir_id) FROM SEHIR));
SELECT setval(pg_get_serial_sequence('terminal', 'terminal_id'),       (SELECT MAX(terminal_id) FROM TERMINAL));
SELECT setval(pg_get_serial_sequence('guzergah', 'guzergah_id'),       (SELECT MAX(guzergah_id) FROM GUZERGAH));
SELECT setval(pg_get_serial_sequence('otobus_modeli', 'model_id'),     (SELECT MAX(model_id) FROM OTOBUS_MODELI));
SELECT setval(pg_get_serial_sequence('otobus', 'otobus_id'),           (SELECT MAX(otobus_id) FROM OTOBUS));
SELECT setval(pg_get_serial_sequence('koltuk', 'koltuk_id'),           (SELECT MAX(koltuk_id) FROM KOLTUK));
SELECT setval(pg_get_serial_sequence('sefer', 'sefer_id'),             (SELECT MAX(sefer_id) FROM SEFER));
SELECT setval(pg_get_serial_sequence('rezervasyon', 'rezervasyon_id'), (SELECT MAX(rezervasyon_id) FROM REZERVASYON));
SELECT setval(pg_get_serial_sequence('odeme', 'odeme_id'),             (SELECT MAX(odeme_id) FROM ODEME));
SELECT setval(pg_get_serial_sequence('bilet', 'bilet_id'),             (SELECT MAX(bilet_id) FROM BILET));

COMMIT;