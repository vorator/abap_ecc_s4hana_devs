*&---------------------------------------------------------------------*
*& Report ZREP_BATCH_PROCESSOR
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZREP_BATCH_PROCESSOR.

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  PARAMETERS p_batch TYPE balnrext.
SELECTION-SCREEN END OF BLOCK b1.

START-OF-SELECTION.
  DATA(lo_processor) = NEW zcl_batch_processor( ).

  lo_processor->run_batch(
    EXPORTING
      iv_batch_id = p_batch
    IMPORTING
      et_results  = DATA(lt_results)
      es_summary  = DATA(ls_summary) ).

  IF ls_summary-log_saved = abap_true.
    COMMIT WORK AND WAIT.
  ENDIF.

  DATA(lv_summary_msg) = |Batch { ls_summary-extnumber }: Total={ ls_summary-total }, OK={ ls_summary-succeeded }, Warn={ ls_summary-warnings }, Err={ ls_summary-errors } (LogSaved={ ls_summary-log_saved }).|.
  MESSAGE lv_summary_msg TYPE 'I'.

  TRY.
      cl_salv_table=>factory(
        IMPORTING
          r_salv_table = DATA(lo_alv)
        CHANGING
          t_table      = lt_results ).

      lo_alv->get_functions( )->set_all( abap_true ).
      lo_alv->get_columns( )->set_optimize( abap_true ).
      lo_alv->get_display_settings( )->set_list_header(
        CONV lvc_title( |Batch Results — { ls_summary-extnumber }| ) ).

      lo_alv->display( ).

    CATCH cx_salv_msg INTO DATA(lx_salv).
      MESSAGE lx_salv->get_text( ) TYPE 'E'.
  ENDTRY.
