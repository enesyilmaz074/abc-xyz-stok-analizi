/* PROJE 1 - ABC-XYZ Stok Analizi
   Adım 4: Emniyet stoğu (SS) ve yeniden sipariş noktası (ROP)

   SS  = Z x aylık std. sapma x KAREKÖK(tedarik süresi / ay uzunluğu)
   ROP = tedarik süresindeki ortalama talep + SS

   VARSAYIMLAR (veri setinde yok, aşağıdaki tablodan değiştirilebilir):
   - Tedarik süresi: tüm ürünlerde 14 gün ve sabit
   - Hizmet düzeyi: A %95, B %90, C %85
   - Talep yaklaşık normal dağılıyor (Z sınıfında zayıf bir varsayım)
   - Stok değeri satış fiyatıyla hesaplanır, maliyet verisi yoktur */

USE StokAnalizi;
GO

-- 1) PARAMETRELER
DROP TABLE IF EXISTS dbo.StokParametre;
CREATE TABLE dbo.StokParametre (
    ABC          CHAR(1) PRIMARY KEY,
    HizmetDuzeyi DECIMAL(4,2),
    ZDegeri      FLOAT,
    TedarikGun   INT
);
INSERT INTO dbo.StokParametre VALUES
    ('A', 0.95, 1.645, 14),
    ('B', 0.90, 1.282, 14),
    ('C', 0.85, 1.036, 14);
GO

-- 2) EMNİYET STOĞU VE YENİDEN SİPARİŞ NOKTASI
DROP TABLE IF EXISTS dbo.StokPolitikasi;

WITH Hesap AS (
    SELECT u.UrunKodu, u.UrunAdi, u.ABC, u.XYZ, u.Sinif, u.YillikAdet, u.YillikCiro,
           u.AylikOrtalama, u.AylikStdSapma, u.CV, u.SatisOlanAy,
           p.HizmetDuzeyi, p.TedarikGun,
           CAST(u.YillikCiro AS FLOAT) / u.YillikAdet AS OrtFiyat,
           u.AylikOrtalama * p.TedarikGun / (365E0 / 12) AS TedarikTalebi,
           CAST(CEILING(ROUND(p.ZDegeri * u.AylikStdSapma
                * SQRT(p.TedarikGun / (365E0 / 12)), 4)) AS INT) AS EmniyetStogu
    FROM dbo.UrunABCXYZ AS u
    JOIN dbo.StokParametre AS p
      ON p.ABC = u.ABC COLLATE DATABASE_DEFAULT
)
SELECT *,
       CAST(CEILING(ROUND(TedarikTalebi, 4)) AS INT) + EmniyetStogu AS YenidenSiparisNoktasi,
       CAST(EmniyetStogu * OrtFiyat AS DECIMAL(18,2)) AS EmniyetStokDegeri
INTO dbo.StokPolitikasi
FROM Hesap;
GO

-- SONUÇ 1: Sınıf bazında emniyet stoğu
SELECT Sinif, COUNT(*) AS UrunSayisi,
       SUM(EmniyetStogu) AS EmniyetStogu,
       SUM(EmniyetStokDegeri) AS StokDegeri,
       CAST(100.0 * SUM(EmniyetStokDegeri)
            / SUM(SUM(EmniyetStokDegeri)) OVER () AS DECIMAL(5,1)) AS DegerYuzde
FROM dbo.StokPolitikasi
GROUP BY Sinif
ORDER BY Sinif;

-- SONUÇ 2: En çok ciro yapan 10 ürünün stok politikası
SELECT TOP 10 UrunKodu, UrunAdi, Sinif,
       CAST(AylikOrtalama AS DECIMAL(10,1)) AS AylikOrtalama,
       CAST(CV AS DECIMAL(5,2)) AS CV,
       EmniyetStogu, YenidenSiparisNoktasi
FROM dbo.StokPolitikasi
ORDER BY YillikCiro DESC;
GO
