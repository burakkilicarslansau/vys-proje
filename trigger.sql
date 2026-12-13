CREATE OR REPLACE FUNCTION trg_fn_sefer_otobus_cakisma()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.durum = 'IPTAL' THEN
        RETURN NEW;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM SEFER s
        WHERE s.otobus_id = NEW.otobus_id
          AND s.durum <> 'IPTAL'
          AND (TG_OP = 'INSERT' OR s.sefer_id <> NEW.sefer_id)
          AND s.kalkis_zamani < NEW.varis_zamani
          AND s.varis_zamani  > NEW.kalkis_zamani
    ) THEN
        RAISE EXCEPTION 'Seçilen otobüs bu saat aralığında başka bir sefere atanmış.';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sefer_otobus_cakisma ON SEFER;
CREATE TRIGGER trg_sefer_otobus_cakisma
BEFORE INSERT OR UPDATE ON SEFER
FOR EACH ROW
EXECUTE FUNCTION trg_fn_sefer_otobus_cakisma();

CREATE OR REPLACE FUNCTION trg_fn_sefer_personel_kontrol()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_kalkis TIMESTAMP;
    v_varis  TIMESTAMP;
    v_durum  VARCHAR;
BEGIN
    IF NEW.rol = 'SOFOR' AND NOT EXISTS (
        SELECT 1 FROM SOFOR WHERE personel_id = NEW.personel_id
    ) THEN
        RAISE EXCEPTION 'Seçilen personel şoför olarak kayıtlı değil.';
    END IF;

    IF NEW.rol = 'MUAVIN' AND NOT EXISTS (
        SELECT 1 FROM MUAVIN WHERE personel_id = NEW.personel_id
    ) THEN
        RAISE EXCEPTION 'Seçilen personel muavin olarak kayıtlı değil.';
    END IF;

    SELECT s.kalkis_zamani, s.varis_zamani, s.durum
    INTO v_kalkis, v_varis, v_durum
    FROM SEFER s
    WHERE s.sefer_id = NEW.sefer_id;

    IF v_durum = 'IPTAL' THEN
        RETURN NEW;
    END IF;

    IF EXISTS (
        SELECT 1
        FROM SEFER_PERSONEL sp
        JOIN SEFER s ON s.sefer_id = sp.sefer_id
        WHERE sp.personel_id = NEW.personel_id
          AND s.durum <> 'IPTAL'
          AND sp.sefer_id <> NEW.sefer_id
          AND NOT (TG_OP = 'UPDATE' AND sp.sefer_id = OLD.sefer_id AND sp.personel_id = OLD.personel_id)
          AND s.kalkis_zamani < v_varis
          AND s.varis_zamani  > v_kalkis
    ) THEN
        RAISE EXCEPTION 'Seçilen personel bu saat aralığında başka bir seferde görevli.';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sefer_personel_kontrol ON SEFER_PERSONEL;
CREATE TRIGGER trg_sefer_personel_kontrol
BEFORE INSERT OR UPDATE ON SEFER_PERSONEL
FOR EACH ROW
EXECUTE FUNCTION trg_fn_sefer_personel_kontrol();

CREATE OR REPLACE FUNCTION trg_fn_bilet_gecerlilik_kontrol()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_sefer_durum   VARCHAR;
    v_kalkis_zamani TIMESTAMP;
    v_otobus_model  INT;
    v_koltuk_model  INT;
BEGIN
    SELECT s.durum, s.kalkis_zamani, o.model_id
    INTO v_sefer_durum, v_kalkis_zamani, v_otobus_model
    FROM SEFER s
    JOIN OTOBUS o ON o.otobus_id = s.otobus_id
    WHERE s.sefer_id = NEW.sefer_id;

    SELECT k.model_id
    INTO v_koltuk_model
    FROM KOLTUK k
    WHERE k.koltuk_id = NEW.koltuk_id;

    IF v_koltuk_model IS DISTINCT FROM v_otobus_model THEN
        RAISE EXCEPTION 'Seçilen koltuk bu seferdeki otobüs modeline ait değil.';
    END IF;

    IF NEW.durum <> 'IPTAL' AND (
        TG_OP = 'INSERT'
        OR OLD.durum = 'IPTAL'
        OR OLD.sefer_id <> NEW.sefer_id
    ) THEN
        IF v_sefer_durum <> 'PLANLANDI' THEN
            RAISE EXCEPTION 'Yalnızca planlanmış seferlere bilet kesilebilir.';
        END IF;

        IF v_kalkis_zamani <= NOW() THEN
            RAISE EXCEPTION 'Kalkış zamanı geçmiş bir sefere bilet kesilemez.';
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_bilet_gecerlilik_kontrol ON BILET;
CREATE TRIGGER trg_bilet_gecerlilik_kontrol
BEFORE INSERT OR UPDATE ON BILET
FOR EACH ROW
EXECUTE FUNCTION trg_fn_bilet_gecerlilik_kontrol();

CREATE OR REPLACE FUNCTION trg_fn_bilet_yan_koltuk_cinsiyet()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_model_id INT;
    v_sira_no  INT;
    v_blok     VARCHAR;
    v_cinsiyet CHAR(1);
BEGIN
    IF NEW.durum = 'IPTAL' THEN
        RETURN NEW;
    END IF;

    IF TG_OP = 'UPDATE'
       AND OLD.durum <> 'IPTAL'
       AND OLD.sefer_id = NEW.sefer_id
       AND OLD.koltuk_id = NEW.koltuk_id
       AND OLD.yolcu_id = NEW.yolcu_id
       AND OLD.rezervasyon_id = NEW.rezervasyon_id THEN
        RETURN NEW;
    END IF;

    SELECT y.cinsiyet
    INTO v_cinsiyet
    FROM YOLCU y
    WHERE y.kisi_id = NEW.yolcu_id;

    IF v_cinsiyet <> 'E' THEN
        RETURN NEW;
    END IF;

    SELECT k.model_id, k.sira_no, k.blok
    INTO v_model_id, v_sira_no, v_blok
    FROM KOLTUK k
    WHERE k.koltuk_id = NEW.koltuk_id;

    IF EXISTS (
        SELECT 1
        FROM BILET b
        JOIN KOLTUK k ON k.koltuk_id = b.koltuk_id
        JOIN YOLCU y  ON y.kisi_id = b.yolcu_id
        WHERE b.sefer_id = NEW.sefer_id
          AND b.durum <> 'IPTAL'
          AND (TG_OP = 'INSERT' OR b.bilet_id <> NEW.bilet_id)
          AND k.model_id = v_model_id
          AND k.sira_no  = v_sira_no
          AND k.blok     = v_blok
          AND k.koltuk_id <> NEW.koltuk_id
          AND b.rezervasyon_id <> NEW.rezervasyon_id
          AND y.cinsiyet = 'K'
    ) THEN
        RAISE EXCEPTION 'Farklı rezervasyondaki kadın yolcunun yanına erkek yolcu için bilet kesilemez.';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_bilet_yan_koltuk_cinsiyet ON BILET;
CREATE TRIGGER trg_bilet_yan_koltuk_cinsiyet
BEFORE INSERT OR UPDATE ON BILET
FOR EACH ROW
EXECUTE FUNCTION trg_fn_bilet_yan_koltuk_cinsiyet();

CREATE OR REPLACE FUNCTION trg_fn_bilet_iptal_kayit()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_kalkis_zamani TIMESTAMP;
    v_kalan_saat    NUMERIC;
    v_iade_tutari   DECIMAL(10,2);
BEGIN
    IF OLD.durum <> 'SATILDI' THEN
        v_iade_tutari := 0.00;
    ELSE
        SELECT s.kalkis_zamani
        INTO v_kalkis_zamani
        FROM SEFER s
        WHERE s.sefer_id = NEW.sefer_id;

        v_kalan_saat := EXTRACT(EPOCH FROM (v_kalkis_zamani - NOW())) / 3600.0;

        IF v_kalan_saat >= 24 THEN
            v_iade_tutari := NEW.fiyat;
        ELSIF v_kalan_saat >= 2 THEN
            v_iade_tutari := ROUND(NEW.fiyat * 0.50, 2);
        ELSE
            v_iade_tutari := 0.00;
        END IF;
    END IF;

    INSERT INTO BILET_IPTAL (bilet_id, iptal_zamani, iade_tutari, neden)
    VALUES (
        NEW.bilet_id,
        NOW(),
        v_iade_tutari,
        'Bilet durumu doğrudan IPTAL olarak güncellendi.'
    )
    ON CONFLICT (bilet_id) DO NOTHING;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_bilet_iptal_kayit ON BILET;
CREATE TRIGGER trg_bilet_iptal_kayit
AFTER UPDATE OF durum ON BILET
FOR EACH ROW
WHEN (NEW.durum = 'IPTAL' AND OLD.durum IS DISTINCT FROM 'IPTAL')
EXECUTE FUNCTION trg_fn_bilet_iptal_kayit();