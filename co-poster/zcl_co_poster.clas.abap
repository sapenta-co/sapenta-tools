"! <p class="shorttext synchronized">Sapenta - Manuel CO kayıtları için tek arayüz</p>
"! One entry point for manual CO postings: KB11N, KB15N, KB21N, KB31N, KB41N.
"!
"! Fikir: Bu beş işlemin BAPI'leri aynı kalıpta çalışır
"! (DOC_HEADER + DOC_ITEMS + RETURN). İşlem türünü parametre olarak
"! verin, satırları tek bir yapıyla doldurun; sınıf doğru BAPI'yi
"! çağırır, hataları toplar, test/commit'i yönetir.
"!
"! Idea: the BAPIs of these five transactions share one pattern
"! (DOC_HEADER + DOC_ITEMS + RETURN). Pass the posting type, fill the
"! lines in one generic structure; the class dispatches to the right
"! BAPI, collects messages and handles test run / commit.
CLASS zcl_co_poster DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC.

  PUBLIC SECTION.

    "! İşlem türleri / posting types
    CONSTANTS:
      BEGIN OF c_type,
        primary_costs TYPE char2 VALUE 'PC', "! KB11N - masraf aktarımı
        manual_alloc  TYPE char2 VALUE 'MA', "! KB15N - manuel dağıtım
        activity      TYPE char2 VALUE 'AA', "! KB21N - faaliyet dağıtımı
        stat_key_fig  TYPE char2 VALUE 'SK', "! KB31N - istatistiksel rakam
        revenues      TYPE char2 VALUE 'RV', "! KB41N - gelir aktarımı
      END OF c_type.

    "! Tek satır yapısı / one generic line.
    "! Gönderen (send_*) ve alan (rec_*) nesnelerinden işleme uyanlar doldurulur.
    TYPES:
      BEGIN OF ty_line,
        send_cctr     TYPE kostl,       "! gönderen masraf yeri
        send_order    TYPE aufnr,       "! gönderen sipariş
        send_wbs      TYPE ps_posid,    "! gönderen PYP
        send_activity TYPE lstar,       "! gönderen faaliyet türü (KB21N)
        rec_cctr      TYPE kostl,       "! alan masraf yeri
        rec_order     TYPE aufnr,       "! alan sipariş
        rec_wbs       TYPE ps_posid,    "! alan PYP
        cost_elem     TYPE kstar,       "! masraf çeşidi (KB11N/KB15N/KB41N)
        stat_key_fig  TYPE stagr,       "! istatistiksel rakam (KB31N)
        value         TYPE bapicurr_d,  "! tutar (KB11N/KB15N/KB41N)
        currency      TYPE waers,       "! para birimi
        quantity      TYPE bapiqty,     "! miktar (KB21N faaliyet, KB31N rakam)
        unit          TYPE meins,       "! birim
        text          TYPE sgtxt,       "! satır metni
      END OF ty_line,
      tt_line TYPE STANDARD TABLE OF ty_line WITH DEFAULT KEY.

    TYPES tt_return TYPE STANDARD TABLE OF bapiret2 WITH DEFAULT KEY.

    "! @parameter iv_co_area | Kontrol alanı
    "! @parameter iv_doc_date | Belge tarihi
    "! @parameter iv_pstng_date | Kayıt tarihi
    "! @parameter iv_header_text | Belge başlık metni
    METHODS constructor
      IMPORTING
        iv_co_area     TYPE kokrs
        iv_doc_date    TYPE bldat DEFAULT sy-datum
        iv_pstng_date  TYPE budat DEFAULT sy-datum
        iv_header_text TYPE bktxt OPTIONAL.

    "! Kaydı atar / posts the document.
    "! @parameter iv_type | c_type-* sabitlerinden biri
    "! @parameter it_lines | satırlar
    "! @parameter iv_test | 'X' ise yalnız CHECK; kayıt atılmaz
    "! @parameter ev_doc_no | oluşan CO belge numarası
    "! @parameter et_return | BAPI mesajları
    "! @parameter rv_ok | hata yoksa abap_true
    METHODS post
      IMPORTING
        iv_type          TYPE char2
        it_lines         TYPE tt_line
        iv_test          TYPE abap_bool DEFAULT abap_false
      EXPORTING
        ev_doc_no        TYPE co_belnr
        et_return        TYPE tt_return
      RETURNING
        VALUE(rv_ok)     TYPE abap_bool.

  PRIVATE SECTION.
    DATA ms_header TYPE bapidochdrp.

    METHODS post_primary_costs
      IMPORTING it_lines TYPE tt_line iv_test TYPE abap_bool
      EXPORTING et_return TYPE tt_return.
    METHODS post_manual_alloc
      IMPORTING it_lines TYPE tt_line iv_test TYPE abap_bool
      EXPORTING et_return TYPE tt_return.
    METHODS post_revenues
      IMPORTING it_lines TYPE tt_line iv_test TYPE abap_bool
      EXPORTING et_return TYPE tt_return.
    METHODS post_activity
      IMPORTING it_lines TYPE tt_line iv_test TYPE abap_bool
      EXPORTING et_return TYPE tt_return.
    METHODS post_stat_key_fig
      IMPORTING it_lines TYPE tt_line iv_test TYPE abap_bool
      EXPORTING et_return TYPE tt_return.

    METHODS has_error
      IMPORTING it_return TYPE tt_return
      RETURNING VALUE(rv_error) TYPE abap_bool.

    METHODS commit_or_rollback
      IMPORTING iv_ok TYPE abap_bool iv_test TYPE abap_bool.

    METHODS doc_no_from_return
      IMPORTING it_return TYPE tt_return
      RETURNING VALUE(rv_doc_no) TYPE co_belnr.

ENDCLASS.


CLASS zcl_co_poster IMPLEMENTATION.

  METHOD constructor.
    ms_header-co_area    = iv_co_area.
    ms_header-docdate    = iv_doc_date.
    ms_header-postgdate  = iv_pstng_date.
    ms_header-doc_hdr_tx = iv_header_text.
    ms_header-username   = sy-uname.
  ENDMETHOD.


  METHOD post.
    CLEAR: ev_doc_no, et_return.

    IF it_lines IS INITIAL.
      et_return = VALUE #( ( type = 'E' id = 'ZCO' number = '001'
                             message = 'Kayıt satırı yok / no lines' ) ).
      rv_ok = abap_false.
      RETURN.
    ENDIF.

    " Tek dağıtım noktası / single dispatch point
    CASE iv_type.
      WHEN c_type-primary_costs.
        post_primary_costs( EXPORTING it_lines = it_lines iv_test = iv_test
                            IMPORTING et_return = et_return ).
      WHEN c_type-manual_alloc.
        post_manual_alloc( EXPORTING it_lines = it_lines iv_test = iv_test
                           IMPORTING et_return = et_return ).
      WHEN c_type-revenues.
        post_revenues( EXPORTING it_lines = it_lines iv_test = iv_test
                       IMPORTING et_return = et_return ).
      WHEN c_type-activity.
        post_activity( EXPORTING it_lines = it_lines iv_test = iv_test
                       IMPORTING et_return = et_return ).
      WHEN c_type-stat_key_fig.
        post_stat_key_fig( EXPORTING it_lines = it_lines iv_test = iv_test
                           IMPORTING et_return = et_return ).
      WHEN OTHERS.
        et_return = VALUE #( ( type = 'E' id = 'ZCO' number = '002'
                               message = |Bilinmeyen işlem türü / unknown type: { iv_type }| ) ).
    ENDCASE.

    rv_ok = xsdbool( has_error( et_return ) = abap_false ).
    commit_or_rollback( iv_ok = rv_ok iv_test = iv_test ).

    IF rv_ok = abap_true AND iv_test = abap_false.
      ev_doc_no = doc_no_from_return( et_return ).
    ENDIF.
  ENDMETHOD.


  METHOD post_primary_costs.
    " KB11N - BAPI_ACC_PRIMARY_COSTS_POST / _CHECK
    DATA lt_items TYPE STANDARD TABLE OF bapipcpitm WITH DEFAULT KEY.

    lt_items = VALUE #( FOR ls IN it_lines
      ( send_cctr   = ls-send_cctr
        send_order  = ls-send_order
        send_wbs_el = ls-send_wbs
        rec_cctr    = ls-rec_cctr
        rec_order   = ls-rec_order
        rec_wbs_el  = ls-rec_wbs
        cost_elem   = ls-cost_elem
        value_tcur  = ls-value
        trans_curr  = ls-currency
        seg_text    = ls-text ) ).

    IF iv_test = abap_true.
      CALL FUNCTION 'BAPI_ACC_PRIMARY_COSTS_CHECK'
        EXPORTING doc_header = ms_header
        TABLES    doc_items  = lt_items
                  return     = et_return.
    ELSE.
      CALL FUNCTION 'BAPI_ACC_PRIMARY_COSTS_POST'
        EXPORTING doc_header = ms_header
        TABLES    doc_items  = lt_items
                  return     = et_return.
    ENDIF.
  ENDMETHOD.


  METHOD post_manual_alloc.
    " KB15N - BAPI_ACC_MANUAL_ALLOC_POST / _CHECK
    DATA lt_items TYPE STANDARD TABLE OF bapimaitm WITH DEFAULT KEY.

    lt_items = VALUE #( FOR ls IN it_lines
      ( send_cctr   = ls-send_cctr
        send_order  = ls-send_order
        send_wbs_el = ls-send_wbs
        rec_cctr    = ls-rec_cctr
        rec_order   = ls-rec_order
        rec_wbs_el  = ls-rec_wbs
        cost_elem   = ls-cost_elem
        value_tcur  = ls-value
        trans_curr  = ls-currency
        seg_text    = ls-text ) ).

    IF iv_test = abap_true.
      CALL FUNCTION 'BAPI_ACC_MANUAL_ALLOC_CHECK'
        EXPORTING doc_header = ms_header
        TABLES    doc_items  = lt_items
                  return     = et_return.
    ELSE.
      CALL FUNCTION 'BAPI_ACC_MANUAL_ALLOC_POST'
        EXPORTING doc_header = ms_header
        TABLES    doc_items  = lt_items
                  return     = et_return.
    ENDIF.
  ENDMETHOD.


  METHOD post_revenues.
    " KB41N - BAPI_ACC_REVENUES_POST / _CHECK
    DATA lt_items TYPE STANDARD TABLE OF bapircitm WITH DEFAULT KEY.

    lt_items = VALUE #( FOR ls IN it_lines
      ( send_cctr   = ls-send_cctr
        send_order  = ls-send_order
        send_wbs_el = ls-send_wbs
        rec_cctr    = ls-rec_cctr
        rec_order   = ls-rec_order
        rec_wbs_el  = ls-rec_wbs
        rev_elem    = ls-cost_elem
        value_tcur  = ls-value
        trans_curr  = ls-currency
        seg_text    = ls-text ) ).

    IF iv_test = abap_true.
      CALL FUNCTION 'BAPI_ACC_REVENUES_CHECK'
        EXPORTING doc_header = ms_header
        TABLES    doc_items  = lt_items
                  return     = et_return.
    ELSE.
      CALL FUNCTION 'BAPI_ACC_REVENUES_POST'
        EXPORTING doc_header = ms_header
        TABLES    doc_items  = lt_items
                  return     = et_return.
    ENDIF.
  ENDMETHOD.


  METHOD post_activity.
    " KB21N - BAPI_ACC_ACTIVITY_ALLOC_POST / _CHECK
    DATA lt_items TYPE STANDARD TABLE OF bapiaaitm WITH DEFAULT KEY.

    lt_items = VALUE #( FOR ls IN it_lines
      ( send_cctr     = ls-send_cctr
        send_activity = ls-send_activity
        rec_cctr      = ls-rec_cctr
        rec_order     = ls-rec_order
        rec_wbs_el    = ls-rec_wbs
        actvty_qty    = ls-quantity
        activityun    = ls-unit
        seg_text      = ls-text ) ).

    IF iv_test = abap_true.
      CALL FUNCTION 'BAPI_ACC_ACTIVITY_ALLOC_CHECK'
        EXPORTING doc_header = ms_header
        TABLES    doc_items  = lt_items
                  return     = et_return.
    ELSE.
      CALL FUNCTION 'BAPI_ACC_ACTIVITY_ALLOC_POST'
        EXPORTING doc_header = ms_header
        TABLES    doc_items  = lt_items
                  return     = et_return.
    ENDIF.
  ENDMETHOD.


  METHOD post_stat_key_fig.
    " KB31N - BAPI_ACC_STAT_KEY_FIG_POST / _CHECK
    DATA lt_items TYPE STANDARD TABLE OF bapiskfitm WITH DEFAULT KEY.

    lt_items = VALUE #( FOR ls IN it_lines
      ( rec_cctr   = ls-rec_cctr
        rec_order  = ls-rec_order
        rec_wbs_el = ls-rec_wbs
        statkeyfig = ls-stat_key_fig
        stat_qty   = ls-quantity
        stat_qty_unit = ls-unit
        seg_text   = ls-text ) ).

    IF iv_test = abap_true.
      CALL FUNCTION 'BAPI_ACC_STAT_KEY_FIG_CHECK'
        EXPORTING doc_header = ms_header
        TABLES    doc_items  = lt_items
                  return     = et_return.
    ELSE.
      CALL FUNCTION 'BAPI_ACC_STAT_KEY_FIG_POST'
        EXPORTING doc_header = ms_header
        TABLES    doc_items  = lt_items
                  return     = et_return.
    ENDIF.
  ENDMETHOD.


  METHOD has_error.
    rv_error = xsdbool( line_exists( it_return[ type = 'E' ] )
                     OR line_exists( it_return[ type = 'A' ] ) ).
  ENDMETHOD.


  METHOD commit_or_rollback.
    IF iv_test = abap_true.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
      RETURN.
    ENDIF.
    IF iv_ok = abap_true.
      CALL FUNCTION 'BAPI_TRANSACTION_COMMIT'
        EXPORTING wait = abap_true.
    ELSE.
      CALL FUNCTION 'BAPI_TRANSACTION_ROLLBACK'.
    ENDIF.
  ENDMETHOD.


  METHOD doc_no_from_return.
    " CO BAPI'leri belge numarasını RETURN içinde (tip S) döner.
    " Sistemdeki mesaj sınıfı/numarası sürüme göre değişebilir; gerekirse
    " MESSAGE_V1 yerine ilgili alanı kullanın.
    READ TABLE it_return INTO DATA(ls_ret) WITH KEY type = 'S'.
    IF sy-subrc = 0.
      rv_doc_no = ls_ret-message_v1.
    ENDIF.
  ENDMETHOD.

ENDCLASS.
