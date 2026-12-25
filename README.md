# ABC-XYZ Stok Analizi ve Emniyet Stoğu Modeli

Bir online perakendecinin 541.910 satırlık gerçek satış verisiyle 3.786 ürünü ciro ve talep düzenine göre sınıflandıran, her ürün için emniyet stoğu ve yeniden sipariş noktası hesaplayan uçtan uca analiz.

**Araçlar:** SQL Server (T-SQL), Power BI (DAX). Kaynak dosyanın biçim dönüşümü için kısa bir Python betiği kullanıldı.

![Dashboard](dashboard.png)

## Problem

Binlerce ürünü aynı dikkatle takip etmek mümkün değil. Az stok satış kaybettirir, fazla stok para bağlar. Bu proje üç soruya cevap arar:

1. Hangi ürünler sıkı takip edilmeli?
2. Her ürün için ne kadar emniyet stoğu gerekir?
3. Sipariş hangi stok seviyesinde verilmeli?

## Bulgular

- Ürünlerin **%21,9'u (828 ürün) cironun %80'ini** oluşturuyor.
- AX ve AZ sınıflarının ciro payları yakın (%24,6 ve %22,0), ancak **AZ yaklaşık 3,6 kat daha fazla emniyet stoğu değeri** gerektiriyor. Stoğa bağlanan paranın ana nedeni talep düzensizliği.
- CZ sınıfı ürünlerin %42,6'sını oluşturuyor ama cironun yalnızca %3,4'ünü getiriyor.
- Satış adedi eylülden itibaren yükselip kasımda zirve yapıyor. Yıl ortalamasına dayalı emniyet stoğu sezon öncesinde yetersiz kalabilir.

| Ürün sayısı | X (düzenli) | Y (dalgalı) | Z (düzensiz) | Toplam |
|---|---|---|---|---|
| **A** | 209 | 325 | 294 | 828 |
| **B** | 93 | 363 | 509 | 965 |
| **C** | 19 | 361 | 1.613 | 1.993 |

## Yöntem

| Adım | Dosya | İçerik |
|---|---|---|
| 0 | `00_veri_donusturme.py` | Tarih ve satır biçimini SQL Server'a uygun hale getirme |
| 1 | `01_veri_yukleme_ve_temizleme.sql` | Yükleme, tekrarlar, iptaller ve ürün dışı kalemlerin ayıklanması (541.910 → 519.795 satır) |
| 2 | `02_abc_siniflandirma.sql` | Kümülatif ciro payına göre ABC (%80 / %95) |
| 3 | `03_xyz_ve_matris.sql` | Aylık talebin değişim katsayısına göre XYZ (0,5 / 1,0) |
| 4 | `04_emniyet_stogu.sql` | Emniyet stoğu ve yeniden sipariş noktası |
| 5 | `ABC_XYZ_Stok_Analizi.pbix` | Etkileşimli dashboard |

**Formüller**

- Değişim katsayısı (CV) = aylık talebin standart sapması / ortalaması
- Emniyet stoğu = Z × aylık standart sapma × √(tedarik süresi / ay uzunluğu)
- Yeniden sipariş noktası = tedarik süresindeki ortalama talep + emniyet stoğu

**Örnek:** REGENCY CAKESTAND 3 TIER (AX) ayda ortalama 1.088 adet satılıyor. 14 günlük talep yaklaşık 501, emniyet stoğu 383, yeniden sipariş noktası 884 adet.

## Varsayımlar ve sınırlamalar

- Veri setinde tedarik süresi yok. Tüm ürünlerde **14 gün ve sabit** varsayıldı.
- Hizmet düzeyleri varsayımdır: A %95, B %90, C %85. Değerler `StokParametre` tablosundan değiştirilebilir.
- Maliyet verisi olmadığı için stok değeri **satış fiyatıyla** hesaplandı.
- Talebin yaklaşık normal dağıldığı varsayıldı. Bu varsayım Z sınıfında zayıftır.
- Satış olmayan aylar 0 sayıldı. Yıl içinde satışa giren ürünler olduğundan düzensiz görünebilir.
- Yalnızca satışla birebir eşleşen iptaller çıkarıldı, kısmi iadeler satıştan düşülmedi.
- Analiz 12 ayı kapsar (Aralık 2010 - Kasım 2011). Tek yıl, mevsimselliğin her yıl tekrarlandığını kanıtlamaz.

## Nasıl çalıştırılır?

1. Kaggle'dan "Online Retail II" (Bojan Tunguz) veri setini indirin.
2. `python 00_veri_donusturme.py online_retail_II.csv online_retail_import.txt`
3. Oluşan dosyayı `C:\StokAnalizi` klasörüne koyun.
4. SQL betiklerini 01'den 04'e sırayla çalıştırın.
5. `.pbix` dosyasını açıp veri kaynağı olarak kendi SQL Server adınızı girin.

## Veri kaynağı

Chen, D. (2012). *Online Retail II*. UCI Machine Learning Repository. https://archive.ics.uci.edu/dataset/502/online+retail+ii

Veri seti boyutu nedeniyle bu depoya eklenmemiştir.

---
Muhammet Enes Yılmaz, Endüstri Mühendisi
