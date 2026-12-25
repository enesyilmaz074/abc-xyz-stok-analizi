"""Adım 0: Kaggle CSV dosyasını SQL Server BULK INSERT için uygun biçime çevirir.

- Satır sonları LF, ayırıcı sekme (tab) olur
- Tarihler ISO biçimine çevrilir (12/1/10 8:26 -> 2010-12-01T08:26:00)
- Değerlere dokunulmaz, satır silinmez

Kullanım: python 00_veri_donusturme.py online_retail_II.csv online_retail_import.txt
"""
import csv
import sys
from datetime import datetime

kaynak, hedef = sys.argv[1], sys.argv[2]

with open(kaynak, encoding="cp1252") as g, \
     open(hedef, "w", encoding="cp1252", newline="\n") as c:
    okuyucu = csv.reader(g)
    baslik = next(okuyucu)
    tarih = baslik.index("InvoiceDate")
    c.write("\t".join(baslik) + "\n")
    adet = 0
    for satir in okuyucu:
        satir[tarih] = datetime.strptime(satir[tarih], "%m/%d/%y %H:%M").isoformat()
        c.write("\t".join(satir) + "\n")
        adet += 1

print(f"{adet} satır yazıldı: {hedef}")
