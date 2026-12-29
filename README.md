# sapenta-tools

SAP CO tarafında işimizi kolaylaştıran küçük, bağımsız ABAP araçları. Müşteriye özel kod içermez; her şey sıfırdan, genel amaçlı yazılmıştır.
Small, standalone ABAP utilities from Sapenta's SAP CO practice. No customer-specific code.

| Araç | Ne yapar |
|---|---|
| [`co-poster`](co-poster/) | KB11N, KB15N, KB21N, KB31N, KB41N için **tek arayüz**: işlem türünü ver, satırları doldur, doğru BAPI çağrılsın |

---

## co-poster — Manuel CO kayıtları için tek arayüz

### Sorun
Excel'den CO kaydı yüklemek isteyen her ekip aynı yoldan geçer: KB11N için bir BDC, KB15N için bir tane daha, KB21N için üçüncüsü… Her biri ayrı ekran, ayrı alan adı, ayrı hata yönetimi. Beş işlem, beş program, beş bakım yükü.

### Gözlem
Bu beş işlemin arkasındaki BAPI'ler **aynı kalıpta**: bir `DOC_HEADER` (kontrol alanı, tarihler), bir `DOC_ITEMS` tablosu (gönderen nesne, alan nesne, masraf çeşidi/faaliyet/rakam, tutar/miktar), bir `RETURN`.

| İşlem | Ne | BAPI |
|---|---|---|
| KB11N | Masraf aktarımı | `BAPI_ACC_PRIMARY_COSTS_POST` |
| KB15N | Manuel dağıtım | `BAPI_ACC_MANUAL_ALLOC_POST` |
| KB21N | Faaliyet dağıtımı | `BAPI_ACC_ACTIVITY_ALLOC_POST` |
| KB31N | İstatistiksel rakam | `BAPI_ACC_STAT_KEY_FIG_POST` |
| KB41N | Gelir aktarımı | `BAPI_ACC_REVENUES_POST` |

Her birinin `_CHECK` eşi test modu için vardır. Hepsi `BAPI_TRANSACTION_COMMIT` ister.

### Çözüm
`ZCL_CO_POSTER`: tek satır yapısı (`ty_line`), tek metot (`post`). İşlem türünü sabitlerden seçersin, satırları doldurursun; sınıf doğru BAPI'ye dağıtır, test/commit/rollback'i yönetir, mesajları toplar.

```abap
DATA(lo_poster) = NEW zcl_co_poster( iv_co_area = '1000' ).

DATA(lt_lines) = VALUE zcl_co_poster=>tt_line(
  ( send_cctr = 'CC100' rec_cctr = 'CC200'
    cost_elem = '0000400000' value = '1000.00' currency = 'TRY'
    text = 'Aylık düzeltme' ) ).

lo_poster->post(
  EXPORTING iv_type   = zcl_co_poster=>c_type-primary_costs   " KB11N
            it_lines  = lt_lines
            iv_test   = abap_true                               " önce kontrol
  IMPORTING ev_doc_no = DATA(lv_doc_no)
            et_return = DATA(lt_return) ).
```

KB15N için sadece `iv_type` değişir. KB21N için `send_activity` + `quantity`, KB31N için `stat_key_fig` + `quantity` doldurulur. Excel yükleme programı tek olur; işlem türü bir sütun.

### Dosyalar
- `co-poster/zcl_co_poster.clas.abap` — sınıf (abapGit biçimi)
- `co-poster/zco_poster_demo.prog.abap` — seçim ekranlı kullanım örneği

### Kurulum
abapGit ile bu repoyu bir Z paketine çekin, ya da iki dosyayı SE24/SE38'de elle oluşturun. ECC 6.0 EHP7+ ve S/4HANA'da çalışır (ABAP 7.40+ sözdizimi).

### Notlar
- Yayın öncesi kendi geliştirme sisteminizde `iv_test = abap_true` ile deneyin; item yapı adları (`BAPIPCPITM`, `BAPIMAITM`, `BAPIRCITM`, `BAPIAAITM`, `BAPISKFITM`) sürüme göre SE37'den doğrulanmalıdır.
- Belge numarası `RETURN` içindeki S mesajından okunur; sürüme göre alan farklı olabilir.
- Tarihçe: ECC'de aynı iş batch-input ile `K_TRANSFER_BDC_WITH_VARNR` (masraf), `K_TRANSFER_REV_BDC_WITH_VARNR` (gelir), `K_ACTIVITY_BDC_WITH_VARNR` (faaliyet), `K_RATIO_BDC_WITH_VARNR` (rakam) fonksiyonlarıyla yapılırdı; giriş varyantı (`VARNR`) ekrandaki nesne alanlarını belirlerdi. BAPI'ler bunların desteklenen karşılığıdır.

---

## English summary

**co-poster** — one entry point for manual CO postings in SAP (KB11N, KB15N, KB21N, KB31N, KB41N). The five BAPIs share one pattern (header + items + return), so `ZCL_CO_POSTER` exposes a single generic line structure and a single `post( type, lines )` method that dispatches to the right BAPI and handles check/commit/rollback. One Excel upload program covers all five transactions; the posting type becomes a column.

Lisans / License: MIT

[sapenta.com.tr](https://sapenta.com.tr) · info@sapenta.com.tr
