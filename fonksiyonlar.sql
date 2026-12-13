CREATE OR REPLACE FUNCTION sefer_ara(
    p_kalkis_sehir_id INT  DEFAULT NULL,
    p_varis_sehir_id  INT  DEFAULT NULL,
    p_tarih           DATE DEFAULT NULL
)
RETURNS TABLE (
    sefer_id          INT,
    guzergah_kod      VARCHAR,
    guzergah_ad       VARCHAR,
    kalkis_sehir      VARCHAR,
    varis_sehir       VARCHAR,
    kalkis_zamani     TIMESTAMP,
    varis_zamani      TIMESTAMP,
    otobus_plaka      VARCHAR,
    otobus_model      TEXT,
    ucret             DECIMAL(10,2),
    bos_koltuk_sayisi INT
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_kalkis_sehir_id IS NOT NULL
       AND p_varis_sehir_id IS NOT NULL
       AND p_kalkis_sehir_id = p_varis_sehir_id THEN
        RAISE EXCEPTION 'Kalkış ve varış şehri aynı olamaz.';
    END IF;

    RETURN QUERY
    SELECT
        s.sefer_id,
        g.kod,
        g.ad,
        sk.ad,
        sv.ad,
        s.kalkis_zamani,
        s.varis_zamani,
        o.plaka,
        (om.marka || ' ' || om.model)::TEXT,
        s.ucret,
        (
            (SELECT COUNT(*)::INT FROM KOLTUK k WHERE k.model_id = o.model_id)
            -
            (SELECT COUNT(*)::INT FROM BILET b WHERE b.sefer_id = s.sefer_id AND b.durum <> 'IPTAL')
        ) AS bos_koltuk_sayisi
    FROM SEFER s
    JOIN GUZERGAH g         ON g.guzergah_id = s.guzergah_id
    JOIN GUZERGAH_DURAK gdk ON gdk.guzergah_id = g.guzergah_id
    JOIN TERMINAL tk        ON tk.terminal_id = gdk.terminal_id
    JOIN SEHIR sk           ON sk.sehir_id = tk.sehir_id
    JOIN GUZERGAH_DURAK gdv ON gdv.guzergah_id = g.guzergah_id
    JOIN TERMINAL tv        ON tv.terminal_id = gdv.terminal_id
    JOIN SEHIR sv           ON sv.sehir_id = tv.sehir_id
    JOIN OTOBUS o           ON o.otobus_id = s.otobus_id
    JOIN OTOBUS_MODELI om   ON om.model_id = o.model_id
    WHERE (p_kalkis_sehir_id IS NULL OR sk.sehir_id = p_kalkis_sehir_id)
      AND (p_varis_sehir_id  IS NULL OR sv.sehir_id = p_varis_sehir_id)
      AND gdk.sira_no = (
          SELECT MIN(gd_min.sira_no)
          FROM GUZERGAH_DURAK gd_min
          WHERE gd_min.guzergah_id = g.guzergah_id
      )
      AND gdv.sira_no = (
          SELECT MAX(gd_max.sira_no)
          FROM GUZERGAH_DURAK gd_max
          WHERE gd_max.guzergah_id = g.guzergah_id
      )
      AND gdk.sira_no < gdv.sira_no
      AND s.durum = 'PLANLANDI'
      AND (p_tarih IS NULL OR s.kalkis_zamani::DATE = p_tarih)
    ORDER BY s.kalkis_zamani;
END;
$$;

CREATE OR REPLACE FUNCTION bos_koltuklari_listele(
    p_sefer_id INT
)
RETURNS TABLE (
    koltuk_id           INT,
    koltuk_no           VARCHAR,
    sira_no             INT,
    blok                VARCHAR,
    konum               VARCHAR,
    yan_koltuk_cinsiyet CHAR(1)
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM SEFER s WHERE s.sefer_id = p_sefer_id) THEN
        RAISE EXCEPTION 'Seçilen sefer bulunamadı.';
    END IF;

    RETURN QUERY
    SELECT
        k.koltuk_id,
        k.koltuk_no,
        k.sira_no,
        k.blok,
        k.konum,
        (
            SELECT y.cinsiyet
            FROM KOLTUK k_yan
            JOIN BILET b_yan ON b_yan.koltuk_id = k_yan.koltuk_id
                            AND b_yan.sefer_id = s.sefer_id
                            AND b_yan.durum <> 'IPTAL'
            JOIN YOLCU y     ON y.kisi_id = b_yan.yolcu_id
            WHERE k_yan.model_id = k.model_id
              AND k_yan.sira_no  = k.sira_no
              AND k_yan.blok     = k.blok
              AND k_yan.koltuk_id <> k.koltuk_id
            LIMIT 1
        ) AS yan_koltuk_cinsiyet
    FROM SEFER s
    JOIN OTOBUS o ON o.otobus_id = s.otobus_id
    JOIN KOLTUK k ON k.model_id = o.model_id
    WHERE s.sefer_id = p_sefer_id
      AND NOT EXISTS (
          SELECT 1
          FROM BILET b
          WHERE b.sefer_id = s.sefer_id
            AND b.koltuk_id = k.koltuk_id
            AND b.durum <> 'IPTAL'
      )
    ORDER BY k.sira_no, k.koltuk_no;
END;
$$;

CREATE OR REPLACE FUNCTION rezervasyon_ve_bilet_olustur(
    p_yolcu_id          INT,
    p_sefer_id          INT,
    p_koltuk_id         INT,
    p_gise_gorevlisi_id INT DEFAULT NULL
)
RETURNS TABLE (
    olusan_rezervasyon_id INT,
    olusan_bilet_id       INT,
    bilet_fiyati          DECIMAL(10,2)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_sefer_durum   VARCHAR;
    v_kalkis_zamani TIMESTAMP;
    v_sefer_ucret   DECIMAL(10,2);
    v_otobus_model  INT;
    v_koltuk_model  INT;
    v_rez_id        INT;
    v_bilet_id      INT;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM YOLCU WHERE kisi_id = p_yolcu_id) THEN
        RAISE EXCEPTION 'Seçilen yolcu kaydı bulunamadı.';
    END IF;

    IF p_gise_gorevlisi_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM GISE_GOREVLISI WHERE personel_id = p_gise_gorevlisi_id
    ) THEN
        RAISE EXCEPTION 'Seçilen gişe görevlisi bulunamadı.';
    END IF;

    SELECT s.durum, s.kalkis_zamani, s.ucret, o.model_id
    INTO v_sefer_durum, v_kalkis_zamani, v_sefer_ucret, v_otobus_model
    FROM SEFER s
    JOIN OTOBUS o ON o.otobus_id = s.otobus_id
    WHERE s.sefer_id = p_sefer_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Seçilen sefer bulunamadı.';
    END IF;

    IF v_sefer_durum <> 'PLANLANDI' THEN
        RAISE EXCEPTION 'Yalnızca planlanmış seferler için bilet oluşturulabilir.';
    END IF;

    IF v_kalkis_zamani <= NOW() THEN
        RAISE EXCEPTION 'Kalkış zamanı geçmiş bir sefere bilet kesilemez.';
    END IF;

    SELECT k.model_id INTO v_koltuk_model
    FROM KOLTUK k
    WHERE k.koltuk_id = p_koltuk_id;

    IF NOT FOUND OR v_koltuk_model <> v_otobus_model THEN
        RAISE EXCEPTION 'Seçilen koltuk bu seferdeki otobüs modeline ait değil.';
    END IF;

    IF EXISTS (
        SELECT 1 FROM BILET
        WHERE sefer_id = p_sefer_id
          AND koltuk_id = p_koltuk_id
          AND durum <> 'IPTAL'
    ) THEN
        RAISE EXCEPTION 'Seçilen koltuk bu seferde zaten dolu.';
    END IF;

    INSERT INTO REZERVASYON (yolcu_id, gise_gorevlisi_id, tarih, durum)
    VALUES (p_yolcu_id, p_gise_gorevlisi_id, NOW(), 'BEKLEMEDE')
    RETURNING rezervasyon_id INTO v_rez_id;

    INSERT INTO BILET (rezervasyon_id, sefer_id, koltuk_id, yolcu_id, durum, fiyat)
    VALUES (v_rez_id, p_sefer_id, p_koltuk_id, p_yolcu_id, 'REZERVE', v_sefer_ucret)
    RETURNING bilet_id INTO v_bilet_id;

    RETURN QUERY SELECT v_rez_id, v_bilet_id, v_sefer_ucret;
END;
$$;

CREATE OR REPLACE FUNCTION bilet_iptal_et(
    p_bilet_id INT,
    p_neden    TEXT
)
RETURNS TABLE (
    iptal_edilen_bilet_id INT,
    iade_tutari           DECIMAL(10,2),
    iade_orani_yuzde      INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_bilet_durum   VARCHAR;
    v_bilet_fiyat   DECIMAL(10,2);
    v_rez_id        INT;
    v_sefer_durum   VARCHAR;
    v_kalkis_zamani TIMESTAMP;
    v_kalan_saat    NUMERIC;
    v_iade_orani    INT;
    v_iade_tutari   DECIMAL(10,2);
BEGIN
    IF p_neden IS NULL OR BTRIM(p_neden) = '' THEN
        RAISE EXCEPTION 'İptal nedeni boş bırakılamaz.';
    END IF;

    SELECT b.durum, b.fiyat, b.rezervasyon_id, s.durum, s.kalkis_zamani
    INTO v_bilet_durum, v_bilet_fiyat, v_rez_id, v_sefer_durum, v_kalkis_zamani
    FROM BILET b
    JOIN SEFER s ON s.sefer_id = b.sefer_id
    WHERE b.bilet_id = p_bilet_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'İptal edilmek istenen bilet bulunamadı.';
    END IF;

    IF v_bilet_durum = 'IPTAL' THEN
        RAISE EXCEPTION 'Bu bilet zaten iptal edilmiş.';
    END IF;

    IF v_sefer_durum = 'TAMAMLANDI' OR v_kalkis_zamani <= NOW() THEN
        RAISE EXCEPTION 'Tamamlanmış veya kalkış zamanı geçmiş seferin bileti iptal edilemez.';
    END IF;

    v_kalan_saat := EXTRACT(EPOCH FROM (v_kalkis_zamani - NOW())) / 3600.0;

    IF v_kalan_saat < 2 THEN
        RAISE EXCEPTION 'Kalkışa 2 saatten az kaldığı için bilet iptal edilemez.';
    END IF;

    IF v_bilet_durum <> 'SATILDI' THEN
        v_iade_orani  := 0;
        v_iade_tutari := 0.00;
    ELSE
        IF v_kalan_saat >= 24 THEN
            v_iade_orani := 100;
        ELSE
            v_iade_orani := 50;
        END IF;
        v_iade_tutari := ROUND(v_bilet_fiyat * (v_iade_orani / 100.0), 2);
    END IF;

    UPDATE BILET
    SET durum = 'IPTAL'
    WHERE bilet_id = p_bilet_id;

    INSERT INTO BILET_IPTAL (bilet_id, iptal_zamani, iade_tutari, neden)
    VALUES (p_bilet_id, NOW(), v_iade_tutari, p_neden)
    ON CONFLICT (bilet_id) DO UPDATE
    SET iptal_zamani = EXCLUDED.iptal_zamani,
        iade_tutari  = EXCLUDED.iade_tutari,
        neden        = EXCLUDED.neden;

    IF NOT EXISTS (
        SELECT 1 FROM BILET
        WHERE rezervasyon_id = v_rez_id
          AND durum <> 'IPTAL'
    ) THEN
        UPDATE REZERVASYON
        SET durum = 'IPTAL'
        WHERE rezervasyon_id = v_rez_id;
    END IF;

    RETURN QUERY SELECT p_bilet_id, v_iade_tutari, v_iade_orani;
END;
$$;