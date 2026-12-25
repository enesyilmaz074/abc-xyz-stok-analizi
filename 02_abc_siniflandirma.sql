/* PROJE 1 - ABC-XYZ Stok Analizi
   Adım 2: ABC sınıflandırması (ciroya göre Pareto)
   Dönem: Aralık 2010 - Kasım 2011 (12 tam ay) */

USE StokAnalizi;
GO

DROP TABLE IF EXISTS dbo.UrunABC;

WITH UrunCiro AS (          -- 1) Her ürünün yıllık cirosu ve adedi
    SELECT UrunKodu,
           MAX(UrunAdi) AS UrunAdi,
           SUM(Miktar)  AS YillikAdet,
           SUM(Tutar)   AS YillikCiro
    FROM dbo.SatisTemiz
    WHERE Tarih < '20111201'
    GROUP BY UrunKodu
),
Kumulatif AS (              -- 2) Büyükten küçüğe sırala, kümülatif topla
    SELECT *,
           ROW_NUMBER() OVER (ORDER BY YillikCiro DESC, UrunKodu) AS CiroSirasi,
           SUM(YillikCiro) OVER (ORDER BY YillikCiro DESC, UrunKodu
                                 ROWS UNBOUNDED PRECEDING) AS KumulatifCiro,
           SUM(YillikCiro) OVER () AS ToplamCiro
    FROM UrunCiro
)
SELECT UrunKodu, UrunAdi, YillikAdet, YillikCiro, CiroSirasi,
       CAST(100.0 * KumulatifCiro / ToplamCiro AS DECIMAL(6,2)) AS KumulatifYuzde,
       CASE WHEN KumulatifCiro <= 0.80 * ToplamCiro THEN 'A'   -- ilk %80
            WHEN KumulatifCiro <= 0.95 * ToplamCiro THEN 'B'   -- sonraki %15
            ELSE 'C' END AS ABC                                -- son %5
INTO dbo.UrunABC
FROM Kumulatif;
GO

-- SONUÇ 1: Sınıf özeti
SELECT ABC,
       COUNT(*) AS UrunSayisi,
       CAST(100.0 * COUNT(*) / SUM(COUNT(*)) OVER () AS DECIMAL(5,1)) AS UrunYuzde,
       SUM(YillikCiro) AS Ciro,
       CAST(100.0 * SUM(YillikCiro) / SUM(SUM(YillikCiro)) OVER () AS DECIMAL(5,1)) AS CiroYuzde
FROM dbo.UrunABC
GROUP BY ABC
ORDER BY ABC;

-- SONUÇ 2: En çok ciro yapan 10 ürün
SELECT TOP 10 CiroSirasi, UrunKodu, UrunAdi, YillikAdet, YillikCiro, KumulatifYuzde, ABC
FROM dbo.UrunABC
ORDER BY CiroSirasi;
GO
