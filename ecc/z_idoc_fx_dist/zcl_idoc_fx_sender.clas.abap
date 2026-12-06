class ZCL_IDOC_FX_SENDER definition
  public
  final
  create public .

public section.
  TYPES:
    BEGIN OF ty_send_result,
      success     TYPE abap_bool,
      docnum      TYPE edi_docnum,
      status      TYPE edi_status,
      ref_date    TYPE datum,
      items_sent  TYPE i,
      message     TYPE string,
      END OF ty_send_result.

    CONSTANTS:
      gc_mestyp   TYPE edi_mestyp  VALUE 'ZFX_RATES_MSG',
      gc_idoctp   TYPE edi_idoctp  VALUE 'ZFX_RATES_01',
      gc_seg_hdr  TYPE edilsegtyp  VALUE 'Z1FX_HDR',
      gc_seg_item TYPE edilsegtyp  VALUE 'Z1FX_ITEM',
      gc_rcvprt   TYPE edi_rcvprt  VALUE 'LS'.

    METHODS send_fx_rates
      IMPORTING
        iv_base_curr  TYPE waers DEFAULT 'EUR'
        iv_rate_date  TYPE datum OPTIONAL
        iv_receiver   TYPE edi_rcvprn DEFAULT 'ZEXT_SUB01'
        iv_commit     TYPE abap_bool DEFAULT abap_true
      RETURNING VALUE(rs_result) TYPE ty_send_result.

protected section.
private section.
  TYPES:
    tt_fx_rates TYPE STANDARD TABLE OF ztb_fx_rates WITH EMPTY KEY,
    tt_edidd    TYPE STANDARD TABLE OF edidd WITH EMPTY KEY.

  METHODS fetch_rates
    IMPORTING
      iv_base_curr  TYPE waers
      iv_rate_date  TYPE datum
    EXPORTING
      ev_used_date  TYPE datum
    RETURNING VALUE(rt_rates) TYPE tt_fx_rates.

  METHODS get_own_logical_system
    RETURNING VALUE(rv_logsys) TYPE logsys.

  METHODS build_control_record
    IMPORTING
      iv_receiver   TYPE edi_rcvprn
    RETURNING VALUE(rs_control) TYPE edidc.

  METHODS build_data_records
    IMPORTING
      iv_base_curr  TYPE waers
      iv_ref_date   TYPE datum
      it_rates      TYPE tt_fx_rates
    RETURNING VALUE(rt_edidd) TYPE tt_edidd.

ENDCLASS.



CLASS ZCL_IDOC_FX_SENDER IMPLEMENTATION.


  METHOD build_control_record.

    rs_control-mestyp = gc_mestyp.
    rs_control-idoctp = gc_idoctp.
    rs_control-rcvprt = gc_rcvprt.
    rs_control-rcvprn = iv_receiver.

  ENDMETHOD.


  METHOD build_data_records.

    DATA: ls_hdr    TYPE z1fx_hdr,
          ls_item   TYPE z1fx_item,
          ls_edidd  TYPE edidd.

    ls_hdr-base_curr  = iv_base_curr.
    ls_hdr-ref_date   = iv_ref_date.
    ls_hdr-source_sys = get_own_logical_system( ).

    ls_edidd-segnam = gc_seg_hdr.
    ls_edidd-sdata  = ls_hdr.
    APPEND ls_edidd TO rt_edidd.

    LOOP AT it_rates INTO DATA(ls_rate).
      CLEAR: ls_item, ls_edidd.

      ls_item-quote_curr  = ls_rate-quote_curr.
      ls_item-rate_date   = ls_rate-rate_date.
      ls_item-exch_rate   = |{ ls_rate-exch_rate NUMBER = RAW }|.
      ls_item-synced_at   = |{ ls_rate-synced_at NUMBER = RAW }|.

      ls_edidd-segnam     = gc_seg_item.
      ls_edidd-sdata      = ls_item.
      APPEND ls_edidd TO rt_edidd.
    ENDLOOP.

  ENDMETHOD.


  METHOD fetch_rates.

    ev_used_date = iv_rate_date.

    IF ev_used_date IS INITIAL.
      SELECT MAX( rate_date )
        FROM ztb_fx_rates
        WHERE base_curr = @iv_base_curr
        INTO @ev_used_date.
    ENDIF.

    IF ev_used_date IS INITIAL.
      RETURN.
    ENDIF.

    SELECT *
      FROM ztb_fx_rates
      WHERE base_curr = @iv_base_curr AND rate_date = @ev_used_date
      ORDER BY quote_curr ASCENDING
      INTO TABLE @rt_rates.

  ENDMETHOD.


  METHOD get_own_logical_system.

    CALL FUNCTION 'OWN_LOGICAL_SYSTEM_GET'
      IMPORTING
        own_logical_system              = rv_logsys
      EXCEPTIONS
        own_logical_system_not_defined  = 1
        OTHERS                          = 2.

    IF sy-subrc <> 0.
      rv_logsys = |{ sy-sysid }CLNT{ sy-mandt }|.
    ENDIF.

  ENDMETHOD.


  METHOD send_fx_rates.

    DATA: lt_comm_control TYPE STANDARD TABLE OF edidc,
          lv_used_date    TYPE datum.

    DATA(lt_rates) = fetch_rates(
      EXPORTING
        iv_base_curr = iv_base_curr
        iv_rate_date = iv_rate_date
      IMPORTING
        ev_used_date = lv_used_date ).

    IF lt_rates IS INITIAL.
      rs_result-success = abap_false.
      rs_result-message = |No FX rates found in ZTB_FX_RATES for base currency { iv_base_curr }.|.
      RETURN.
    ENDIF.

    DATA(ls_control) = build_control_record( iv_receiver ).
    DATA(lt_edidd) = build_data_records(
      iv_base_curr = iv_base_curr
      iv_ref_date = lv_used_date
      it_rates = lt_rates ).

    CALL FUNCTION 'MASTER_IDOC_DISTRIBUTE'
      EXPORTING
        master_idoc_control             = ls_control
      TABLES
        communication_idoc_control      = lt_comm_control
        master_idoc_data                = lt_edidd
      EXCEPTIONS
        error_in_idoc_control           = 1
        error_writing_idoc_status       = 2
        error_in_idoc_data              = 3
        sending_logical_system_inknown  = 4
        OTHERS                          = 5.

    IF sy-subrc <> 0.
      rs_result-success = abap_false.
      rs_result-message = |MASTER_IDOC_DISTRIBUTE failed with sy-subrc = { sy-subrc }.|.
      RETURN.
    ENDIF.

    IF lt_comm_control IS INITIAL.
      rs_result-success = abap_false.
      rs_result-message = |No communication IDoc created. Check WE20 Partner Profile for { iv_receiver }.|.
      RETURN.
    ENDIF.

    DATA(ls_comm) = lt_comm_control[ 1 ].

    IF iv_commit = abap_true.
      CALL FUNCTION 'DB_COMMIT'.
      CALL FUNCTION 'DEQUEUE_ALL'.
      COMMIT WORK AND WAIT.

      " Ler o estado final após o dispatch imediato para o porto
      SELECT SINGLE status
        FROM edidc
        WHERE docnum = @ls_comm-docnum
        INTO @rs_result-status.
    ELSE.
      rs_result-status = ls_comm-status.
    ENDIF.

    DATA(lv_docnum_clean) = condense( |{ ls_comm-docnum ALPHA = OUT }| ).

    rs_result-success    = abap_true.
    rs_result-docnum     = ls_comm-docnum.
    rs_result-ref_date   = lv_used_date.
    rs_result-items_sent = lines( lt_rates ).
    rs_result-message    = |IDoc { lv_docnum_clean } dispatched (Status { rs_result-status }) with { rs_result-items_sent } rates.|.

  ENDMETHOD.
ENDCLASS.
