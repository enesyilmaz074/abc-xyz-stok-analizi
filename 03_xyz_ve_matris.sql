/* PROJE 1 - ABC-XYZ Stok Analizi
   Adım 3: XYZ sınıflandırması (talep düzenliliği) ve ABC-XYZ matrisi
   Değişim katsayısı (CV) = aylık talebin standart sapması / ortalaması
   X: CV <= 0,5 (düzenli)  Y: 0,5 < CV <= 1,0 (dalgalı)  Z: CV > 1,0 (düzensiz) */

USE StokAnalizi;
GO

-- 1) AYLIK TALEP: satış olmayan aylar 0 olarak eklenir
DROP TABLE IF EXISTS dbo.AylikTalep;

WITH Aylar AS (
    SELECT DISTINCT DATEFROMPARTS(YEAR(Tarih), MONTH(Tarih), 1) AS Ay
    FROM dbo.SatisTemiz
    WHERE Tarih < '20111201'
),
Satis AS (
    SELECT UrunKodu,
           DATEFROMPARTS(YEAR(Tarih), MONTH(Tarih), 1) AS Ay,
           SUM(Miktar) AS Adet
    FROM dbo.SatisTemiz
    WHERE Tarih < '20111201'
    GROUP BY UrunKodu, DATEFROMPARTS(YEAR(Tarih), MONTH(Tarih), 1)
)
SELECT u.UrunKodu, a.Ay, COALESCE(s.Adet, 0) AS Adet
INTO dbo.AylikTalep
FROM dbo.UrunABC AS u
CROSS JOIN Aylar AS a
LEFT JOIN Satis AS s ON s.UrunKodu = u.UrunKodu AND s.Ay = a.Ay;
GO

-- 2) XYZ SINIFI
DROP TABLE IF EXISTS dbo.UrunABCXYZ;

WITH Istatistik AS (
    SELECT UrunKodu,
           AVG(CAST(Adet AS FLOAT))   AS AylikOrtalama,
           STDEV(CAST(Adet AS FLOAT)) AS AylikStdSapma,
           SUM(CASE WHEN Adet > 0 THEN 1 ELSE 0 END) AS SatisOlanAy
    FROM dbo.AylikTalep
    GROUP BY UrunKodu
),
Siniflar AS (
    SELECT a.UrunKodu, a.UrunAdi, a.YillikAdet, a.YillikCiro, a.ABC,
           i.AylikOrtalama, i.AylikStdSapma, i.SatisOlanAy,
           ROUND(i.AylikStdSapma / i.AylikOrtalama, 4) AS CV,
           CASE WHEN ROUND(i.AylikStdSapma / i.AylikOrtalama, 4) <= 0.5 THEN 'X'
                WHEN ROUND(i.AylikStdSapma / i.AylikOrtalama, 4) <= 1.0 THEN 'Y'
                ELSE 'Z' END AS XYZ
    FROM dbo.UrunABC AS a
    JOIN Istatistik AS i ON i.UrunKodu = a.UrunKodu
)
SELECT *, ABC + XYZ AS Sinif
INTO dbo.UrunABCXYZ
FROM Siniflar;
GO

-- SONUÇ 1: ABC-XYZ matrisi (ürün sayısı)
SELECT ABC,
       SUM(CASE WHEN XYZ = 'X' THEN 1 ELSE 0 END) AS X,
       SUM(CASE WHEN XYZ = 'Y' THEN 1 ELSE 0 END) AS Y,
       SUM(CASE WHEN XYZ = 'Z' THEN 1 ELSE 0 END) AS Z,
       COUNT(*) AS Toplam
FROM dbo.UrunABCXYZ
GROUP BY ABC
ORDER BY ABC;

-- SONUÇ 2: Sınıfların ciro payı
SELECT Sinif, COUNT(*) AS UrunSayisi, SUM(YillikCiro) AS Ciro,
       CAST(100.0 * SUM(YillikCiro) / SUM(SUM(YillikCiro)) OVER () AS DECIMAL(5,1)) AS CiroYuzde
FROM dbo.UrunABCXYZ
GROUP BY Sinif
ORDER BY Sinif;
GO
