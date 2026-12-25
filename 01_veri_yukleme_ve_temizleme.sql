/* PROJE 1 - ABC-XYZ Stok Analizi
   Adım 1: Ham veriyi yükleme ve temizleme
   Dosya yeri: C:\StokAnalizi\online_retail_import.txt */

IF DB_ID('StokAnalizi') IS NULL CREATE DATABASE StokAnalizi;
GO
USE StokAnalizi;
GO

-- 1) HAM TABLO: veriye dokunmadan olduğu gibi alınır
DROP TABLE IF EXISTS dbo.SatisHam;
CREATE TABLE dbo.SatisHam (
    FaturaNo   VARCHAR(20)  COLLATE Latin1_General_CI_AS,
    UrunKodu   VARCHAR(20)  COLLATE Latin1_General_CI_AS,
    UrunAdi    VARCHAR(100) COLLATE Latin1_General_CI_AS,
    Miktar     INT,
    Tarih      DATETIME2(0),
    BirimFiyat DECIMAL(12,5),
    MusteriNo  VARCHAR(20)  COLLATE Latin1_General_CI_AS,
    Ulke       VARCHAR(50)  COLLATE Latin1_General_CI_AS
);
GO

BULK INSERT dbo.SatisHam
FROM 'C:\StokAnalizi\online_retail_import.txt'
WITH (FIRSTROW = 2, FIELDTERMINATOR = '\t', ROWTERMINATOR = '0x0a',
      CODEPAGE = '1252', TABLOCK);
GO

-- 2) TEMİZ TABLO
-- DISTINCT           : birebir aynı satırları teke indirir
-- Miktar, BirimFiyat : iptal, stok düzeltme ve bedelsiz kayıtları eler
-- UrunKodu           : kargo, banka masrafı, hediye çeki gibi kalemleri eler
DROP TABLE IF EXISTS dbo.SatisTemiz;
SELECT DISTINCT
    FaturaNo,
    UPPER(TRIM(UrunKodu)) AS UrunKodu,
    TRIM(UrunAdi)         AS UrunAdi,
    Miktar, Tarih, BirimFiyat, MusteriNo, Ulke,
    CAST(Miktar * BirimFiyat AS DECIMAL(18,2)) AS Tutar
INTO dbo.SatisTemiz
FROM dbo.SatisHam
WHERE Miktar > 0
  AND BirimFiyat > 0
  AND UrunKodu LIKE '[0-9][0-9][0-9][0-9][0-9]%';
GO

-- 3) TAMAMI İPTAL EDİLEN SATIŞLAR
-- C ile başlayan iptal kaydı, aynı müşteri + ürün + miktar + fiyatla
-- bire bir eşleşiyorsa satış gerçek talep sayılmaz ve silinir.
WITH Satis AS (
    SELECT FaturaNo, UrunKodu, Miktar, Tarih, BirimFiyat, MusteriNo,
           ROW_NUMBER() OVER (PARTITION BY MusteriNo, UrunKodu, Miktar, BirimFiyat
                              ORDER BY Tarih, FaturaNo) AS Sira
    FROM dbo.SatisTemiz
    WHERE MusteriNo IS NOT NULL
),
IptalTekil AS (
    SELECT DISTINCT FaturaNo, UPPER(TRIM(UrunKodu)) AS UrunKodu,
           -Miktar AS Miktar, Tarih, BirimFiyat, MusteriNo
    FROM dbo.SatisHam
    WHERE FaturaNo LIKE 'C%' AND Miktar < 0 AND MusteriNo IS NOT NULL
),
Iptal AS (
    SELECT UrunKodu, Miktar, Tarih, BirimFiyat, MusteriNo,
           ROW_NUMBER() OVER (PARTITION BY MusteriNo, UrunKodu, Miktar, BirimFiyat
                              ORDER BY Tarih, FaturaNo) AS Sira
    FROM IptalTekil
)
DELETE s
FROM Satis AS s
JOIN Iptal AS i
  ON  i.MusteriNo = s.MusteriNo AND i.UrunKodu   = s.UrunKodu
  AND i.Miktar    = s.Miktar    AND i.BirimFiyat = s.BirimFiyat
  AND i.Sira      = s.Sira      AND i.Tarih     >= s.Tarih;
GO

-- 4) KONTROL
SELECT (SELECT COUNT(*) FROM dbo.SatisHam) AS HamSatir,
       COUNT(*)                 AS TemizSatir,
       COUNT(DISTINCT UrunKodu) AS UrunSayisi,
       MIN(Tarih)               AS IlkTarih,
       MAX(Tarih)               AS SonTarih,
       SUM(Tutar)               AS ToplamCiro
FROM dbo.SatisTemiz;
GO
