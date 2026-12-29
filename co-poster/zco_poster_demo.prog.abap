*&---------------------------------------------------------------------*
*& Report ZCO_POSTER_DEMO
*&---------------------------------------------------------------------*
*& Sapenta - ZCL_CO_POSTER kullanım örneği
*& Aynı program, aynı satır yapısı; işlem türü seçim ekranından gelir.
*& Same program, same line structure; the posting type is a parameter.
*&---------------------------------------------------------------------*
REPORT zco_poster_demo.

PARAMETERS:
  p_kokrs TYPE kokrs OBLIGATORY,
  p_type  TYPE char2 DEFAULT 'PC' OBLIGATORY, " PC MA AA SK RV
  p_test  AS CHECKBOX DEFAULT 'X'.

START-OF-SELECTION.

  DATA(lo_poster) = NEW zcl_co_poster(
    iv_co_area     = p_kokrs
    iv_header_text = 'Sapenta demo' ).

  " Gerçek hayatta satırlar Excel/CSV'den okunur.
  " In real life the lines come from Excel/CSV.
  DATA(lt_lines) = VALUE zcl_co_poster=>tt_line( ).

  CASE p_type.
    WHEN zcl_co_poster=>c_type-primary_costs    " KB11N
      OR zcl_co_poster=>c_type-manual_alloc     " KB15N
      OR zcl_co_poster=>c_type-revenues.        " KB41N
      lt_lines = VALUE #(
        ( send_cctr = 'CC_SOURCE' rec_cctr = 'CC_TARGET'
          cost_elem = '0000400000' value = '1000.00' currency = 'TRY'
          text = 'Sapenta demo satırı' ) ).

    WHEN zcl_co_poster=>c_type-activity.        " KB21N
      lt_lines = VALUE #(
        ( send_cctr = 'CC_SOURCE' send_activity = 'LAB'
          rec_order = '000000100001'
          quantity = '8' unit = 'H'
          text = 'Sapenta demo faaliyet' ) ).

    WHEN zcl_co_poster=>c_type-stat_key_fig.    " KB31N
      lt_lines = VALUE #(
        ( rec_cctr = 'CC_TARGET' stat_key_fig = 'HEADCNT'
          quantity = '12' unit = 'EA'
          text = 'Sapenta demo rakam' ) ).
  ENDCASE.

  DATA(lv_ok) = lo_poster->post(
    EXPORTING iv_type   = p_type
              it_lines  = lt_lines
              iv_test   = xsdbool( p_test = 'X' )
    IMPORTING ev_doc_no = DATA(lv_doc_no)
              et_return = DATA(lt_return) ).

  WRITE: / |Tür: { p_type }  Test: { p_test }  Sonuç: { COND #( WHEN lv_ok = abap_true THEN 'OK' ELSE 'HATA' ) }|.
  IF lv_doc_no IS NOT INITIAL.
    WRITE: / |CO belgesi: { lv_doc_no }|.
  ENDIF.
  ULINE.
  LOOP AT lt_return INTO DATA(ls_ret).
    WRITE: / ls_ret-type, ls_ret-id, ls_ret-number, ls_ret-message.
  ENDLOOP.
