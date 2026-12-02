*&---------------------------------------------------------------------*
*& Report ZREP_SYNC_FX_RATES
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZREP_SYNC_FX_RATES.

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  PARAMETERS: p_base TYPE waers DEFAULT 'EUR' OBLIGATORY,
              p_test AS CHECKBOX DEFAULT abap_false.
SELECTION-SCREEN END OF BLOCK b1.

START-OF-SELECTION.
  DATA(lo_manager) = NEW zcl_fx_rate_manager( ).

  lo_manager->sync_rates(
    EXPORTING
      iv_base_curr = p_base
      iv_test_run   = p_test
    IMPORTING
      et_rates      = DATA(lt_rates)
      ev_success    = DATA(lv_success)
      ev_message    = DATA(lv_message) ).

  IF lv_success = abap_false.
    MESSAGE lv_message TYPE 'E'.
  ENDIF.

  MESSAGE lv_message TYPE 'S'.

  TRY.
    cl_salv_table=>factory(
      IMPORTING
        r_salv_table  = DATA(lo_alv)
      CHANGING
        t_table       = lt_rates ).

    lo_alv->get_functions( )->set_all( abap_true ).
    lo_alv->get_columns( )->set_optimize( abap_true ).
    lo_alv->get_display_settings( )->set_list_header(
      CONV lvc_title( |FX Rates Synchronized - Base: .{ to_upper( p_base ) }| ) ).
    lo_alv->display( ).

    CATCH cx_salv_msg INTO DATA(lx_salv).
      MESSAGE lx_salv->get_text( ) TYPE 'E'.
  ENDTRY.
