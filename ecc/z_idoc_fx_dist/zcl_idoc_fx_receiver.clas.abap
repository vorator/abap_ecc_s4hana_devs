class ZCL_IDOC_FX_RECEIVER definition
  public
  final
  create public .

public section.
  TYPES:
      tt_edidd  TYPE STANDARD TABLE OF edidd WITH EMPTY KEY,
      tt_status TYPE STANDARD TABLE OF bdidocstat WITH EMPTY KEY,
      tt_retvar TYPE STANDARD TABLE OF bdwfretvar WITH EMPTY KEY.

    CONSTANTS:
      c_msg_type      TYPE edi_mestyp          VALUE 'ZFX_RATES_MSG',
      c_seg_hdr       TYPE edi_segnam          VALUE 'Z1FX_HDR',
      c_seg_item      TYPE edi_segnam          VALUE 'Z1FX_ITEM',
      c_status_ok     TYPE edi_status          VALUE '53',
      c_status_err    TYPE edi_status          VALUE '51',
      c_wf_result_ok  TYPE bdwf_param-result   VALUE '0',
      c_wf_result_err TYPE bdwf_param-result   VALUE '99999',
      c_wf_param_ok   TYPE bdwfretvar-wf_param VALUE 'Processed_IDOCs',
      c_wf_param_err  TYPE bdwfretvar-wf_param VALUE 'Error_IDOCs'.

    METHODS process_idoc
      IMPORTING
        is_control         TYPE edidc
        it_data            TYPE tt_edidd
      EXPORTING
        et_status          TYPE tt_status
        et_return_vars     TYPE tt_retvar
        ev_workflow_result TYPE bdwf_param-result.

protected section.
private section.
  METHODS add_status
      IMPORTING
        iv_docnum TYPE edi_docnum
        iv_status TYPE edi_status
        iv_msgty  TYPE symsgty
        iv_msgv1  TYPE csequence
        iv_msgv2  TYPE csequence OPTIONAL
        iv_msgv3  TYPE csequence OPTIONAL
        iv_msgv4  TYPE csequence OPTIONAL
        iv_segnum TYPE edi_segnum OPTIONAL
      CHANGING
        ct_status TYPE tt_status.

    METHODS parse_rate
      IMPORTING
        iv_rate_char   TYPE char30
      RETURNING
        VALUE(rv_rate) TYPE zde_fx_rate
      RAISING
        cx_sy_conversion_no_number
        cx_sy_conversion_overflow.

ENDCLASS.



CLASS ZCL_IDOC_FX_RECEIVER IMPLEMENTATION.


  METHOD add_status.

    APPEND VALUE bdidocstat(
      docnum = iv_docnum
      status = iv_status
      msgty  = iv_msgty
      msgid  = '00'
      msgno  = '398'
      msgv1  = iv_msgv1
      msgv2  = iv_msgv2
      msgv3  = iv_msgv3
      msgv4  = iv_msgv4
      segnum = iv_segnum
    ) TO ct_status.

  ENDMETHOD.


  METHOD parse_rate.

    DATA(lv_clean) = condense( val = CONV string( iv_rate_char ) ).
    IF lv_clean IS INITIAL.
      RAISE EXCEPTION TYPE cx_sy_conversion_no_number.
    ENDIF.
    rv_rate = lv_clean.

  ENDMETHOD.


  METHOD process_idoc.
    DATA:
      ls_hdr       TYPE z1fx_hdr,
      ls_item      TYPE z1fx_item,
      lv_hdr_found TYPE abap_bool VALUE abap_false,
      lt_subsidiar TYPE STANDARD TABLE OF ztb_fx_subsidiar WITH EMPTY KEY,
      lv_rate      TYPE zde_fx_rate,
      lv_timestamp TYPE timestampl,
      lv_has_error TYPE abap_bool VALUE abap_false.

    CLEAR: et_status, et_return_vars.
    ev_workflow_result = c_wf_result_ok.

    " header segment validation (Z1FX_HDR)
    LOOP AT it_data INTO DATA(ls_data) WHERE docnum = is_control-docnum AND segnam = c_seg_hdr.
      ls_hdr        = ls_data-sdata.
      lv_hdr_found  = abap_true.
      EXIT.
    ENDLOOP.

    IF lv_hdr_found = abap_false.
      add_status(
        EXPORTING
          iv_docnum = is_control-docnum
          iv_status = c_status_err
          iv_msgty  = 'E'
          iv_msgv1  = 'Missing mandatory header segment Z1FX_HDR.'
        CHANGING
          ct_status = et_status ).
      lv_has_error = abap_true.
    ELSEIF ls_hdr-base_curr IS INITIAL OR ls_hdr-ref_date IS INITIAL.
      add_status(
        EXPORTING
          iv_docnum = is_control-docnum
          iv_status = c_status_err
          iv_msgty  = 'E'
          iv_msgv1  = 'Header Z1FX_HDR requires BASE_CURR and REF_DATE.'
          iv_segnum = ls_data-segnum
        CHANGING
          ct_status = et_status ).
      lv_has_error = abap_true.
    ENDIF.

    " item segments validation (Z1FX_ITEM)
    IF lv_has_error = abap_false.
      GET TIME STAMP FIELD lv_timestamp.

      LOOP AT it_data INTO ls_data WHERE docnum = is_control-docnum AND segnam = c_seg_item.
        ls_item = ls_data-sdata.

        IF ls_item-quote_curr IS INITIAL.
          add_status(
            EXPORTING
              iv_docnum = is_control-docnum
              iv_status = c_status_err
              iv_msgty  = 'E'
              iv_msgv1  = 'Missing QUOTE_CURR in segment Z1FX_ITEM.'
              iv_segnum = ls_data-segnum
            CHANGING
              ct_status = et_status ).
          lv_has_error = abap_true.
          CONTINUE.
        ENDIF.

        TRY.
          lv_rate = parse_rate( ls_item-exch_rate ).
          CATCH cx_sy_conversion_no_number cx_sy_conversion_overflow.
            add_status(
              EXPORTING
                iv_docnum = is_control-docnum
                iv_status = c_status_err
                iv_msgty  = 'E'
                iv_msgv1  = |Invalid numeric EXCH_RATE for { ls_item-quote_curr }:|
                iv_msgv2  = condense( CONV string( ls_item-exch_rate ) )
                iv_segnum = ls_data-segnum
              CHANGING
                ct_status = et_status ).
            lv_has_error = abap_true.
            CONTINUE.
        ENDTRY.

        IF lv_rate <= 0.
          add_status(
            EXPORTING
              iv_docnum = is_control-docnum
              iv_status = c_status_err
              iv_msgty  = 'E'
              iv_msgv1  = |EXCH_RATE must be > 0 for { ls_item-quote_curr }.|
              iv_segnum = ls_data-segnum
            CHANGING
              ct_status = et_status ).
          lv_has_error = abap_true.
          CONTINUE.
        ENDIF.

        APPEND VALUE ztb_fx_subsidiar(
          mandt       = sy-mandt
          base_curr   = ls_hdr-base_curr
          quote_curr  = ls_item-quote_curr
          rate_date   = COND #( WHEN ls_item-rate_date IS NOT INITIAL
                                THEN ls_item-rate_date
                                ELSE ls_hdr-ref_date )
          exch_rate   = lv_rate
          idoc_num    = is_control-docnum
          sender_sys  = COND #( WHEN ls_hdr-source_sys IS NOT INITIAL
                                THEN ls_hdr-source_sys
                                ELSE is_control-sndprn )
          received_at = lv_timestamp
        ) TO lt_subsidiar.
      ENDLOOP.

      IF lv_has_error = abap_false AND lt_subsidiar IS INITIAL.
        add_status(
            EXPORTING
              iv_docnum = is_control-docnum
              iv_status = c_status_err
              iv_msgty  = 'E'
              iv_msgv1  = 'No Z1FX_ITEM segments found in IDoc.'
            CHANGING
              ct_status = et_status ).
        lv_has_error = abap_true.
      ENDIF.
    ENDIF.

    " with validation error -> state 51 (unsaved)
    IF lv_has_error = abap_true.
      ev_workflow_result = c_wf_result_err.
      APPEND VALUE bdwfretvar(
        wf_param   = c_wf_param_err
        doc_number = is_control-docnum
      ) TO et_return_vars.
      RETURN.
    ENDIF.

    " persistence at the subsisidary table (uncommited)
    SORT lt_subsidiar BY base_curr quote_curr rate_date.
    DELETE ADJACENT DUPLICATES FROM lt_subsidiar COMPARING base_curr quote_curr rate_date.

    MODIFY ztb_fx_subsidiar FROM table lt_subsidiar.
    IF sy-subrc <> 0.
      add_status(
        EXPORTING
          iv_docnum = is_control-docnum
          iv_status = c_status_err
          iv_msgty  = 'E'
          iv_msgv1  = 'Database error while updating ZTB_FX_SUBSIDIAR.'
        CHANGING
          ct_status = et_status ).
      ev_workflow_result = c_wf_result_err.
      APPEND VALUE bdwfretvar(
        wf_param   = c_wf_param_err
        doc_number = is_control-docnum
      ) TO et_return_vars.
      RETURN.
    ENDIF.

    " success ->  status 53
    add_status(
      EXPORTING
        iv_docnum = is_control-docnum
        iv_status = c_status_ok
        iv_msgty  = 'S'
        iv_msgv1  = 'FX rates posted to ZTB_FX_SUBSIDIAR:'
        iv_msgv2  = |{ lines( lt_subsidiar ) } rates|
        iv_msgv3  = |Base: { ls_hdr-base_curr }|
        iv_msgv4  = |Date: { CONV d( ls_hdr-ref_date ) DATE = USER }|
      CHANGING
        ct_status = et_status ).

    APPEND VALUE bdwfretvar(
      wf_param   = c_wf_param_ok
      doc_number = is_control-docnum
    ) TO et_return_vars.

  ENDMETHOD.
ENDCLASS.
