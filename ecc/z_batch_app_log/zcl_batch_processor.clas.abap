class ZCL_BATCH_PROCESSOR definition
  public
  final
  create public .

public section.
  TYPES:  ty_amount TYPE p LENGTH 15 DECIMALS 2,

          BEGIN OF ty_batch_item,
            doc_id      TYPE c LENGTH 12,
            from_curr   TYPE waers,
            to_curr     TYPE waers,
            orig_amount TYPE ty_amount,
            conv_amount TYPE ty_amount,
            exch_rate   TYPE zde_fx_rate,
            status      TYPE symsgty,
            message     TYPE string,
            END OF ty_batch_item,

          tt_batch_items TYPE STANDARD TABLE OF ty_batch_item WITH EMPTY KEY,

          BEGIN OF ty_batch_summary,
            extnumber   TYPE balnrext,
            total       TYPE i,
            succeeded   TYPE i,
            warnings    TYPE i,
            errors      TYPE i,
            log_saved   TYPE abap_bool,
            END OF ty_batch_summary.

  METHODS run_batch
  IMPORTING
    iv_batch_id TYPE balnrext OPTIONAL
  EXPORTING
    et_results TYPE tt_batch_items
    es_summary TYPE ty_batch_summary.

protected section.
private section.
  CONSTANTS gc_high_amount_limit TYPE ty_amount VALUE '50000.00'.

  METHODS build_sample_payload
    RETURNING VALUE(rt_items) TYPE tt_batch_items.

ENDCLASS.



CLASS ZCL_BATCH_PROCESSOR IMPLEMENTATION.


  METHOD build_sample_payload.
    rt_items = VALUE #(
      ( doc_id = 'INV-2026-001' from_curr = 'EUR' to_curr = 'USD' orig_amount = '1250.00' )
      ( doc_id = 'INV-2026-002' from_curr = 'EUR' to_curr = 'GBP' orig_amount = '4800.50' )
      ( doc_id = 'INV-2026-003' from_curr = 'EUR' to_curr = 'USD' orig_amount = '75000.00' ) " triggers warning
      ( doc_id = 'INV-2026-004' from_curr = 'EUR' to_curr = 'XYZ' orig_amount = '320.00' )   " triggers error (missing pair)
      ( doc_id = 'INV-2026-005' from_curr = 'USD' to_curr = 'EUR' orig_amount = '-150.00' )  " triggers error (negative amount)
      ( doc_id = 'INV-2026-006' from_curr = 'USD' to_curr = 'CHF' orig_amount = '980.00' )
    ).
  ENDMETHOD.


  METHOD run_batch.
    DATA: lv_extnumber TYPE balnrext.

    CLEAR: et_results, es_summary.

    lv_extnumber = COND #(
    WHEN iv_batch_id IS NOT INITIAL THEN iv_batch_id
    ELSE |BATCH_FX_{ sy-datum }_{ sy-uzeit }| ).

    DATA(lo_logger) = NEW zcl_app_logger(
      iv_extnumber = lv_extnumber ).

    DATA(lt_items) = build_sample_payload( ).
    es_summary-extnumber  = lv_extnumber.
    es_summary-total      = lines( lt_items ).

    lo_logger->log_info(
      |Batch started ({ lv_extnumber }) with { es_summary-total } items to preocess| ).

    LOOP AT lt_items INTO DATA(ls_item).
      " validation #1: invalid amount -> error does not stop the lot
      IF ls_item-orig_amount <= 0.
        ls_item-status  = 'E'.
        ls_item-message = |Doc { ls_item-doc_id }: Invalid amount ({ ls_item-orig_amount } { ls_item-from_curr }).|.
        lo_logger->log_error( ls_item-message ).
        es_summary-errors = es_summary-errors + 1.
        APPEND ls_item TO et_results.
        CONTINUE.
      ENDIF.

      " validation #2: locates the most recent quotation @ ZTB_FX_RATES
      SELECT exch_rate, rate_date
        FROM ztb_fx_rates
        WHERE base_curr = @ls_item-from_curr AND quote_curr = @ls_item-to_curr
        ORDER BY rate_date DESCENDING
        INTO TABLE @DATA(lt_rates).
        CONTINUE.

      IF lt_rates IS INITIAL.
        ls_item-status  = 'E'.
        ls_item-message = |Doc { ls_item-doc_id }: Missing FX rate for pair { ls_item-from_curr }->{ ls_item-to_curr }.|.
        lo_logger->log_error( ls_item-message ).
        es_summary-errors = es_summary-errors + 1.
        APPEND ls_item TO et_results.
        CONTINUE.
      ENDIF.

      DATA(ls_rate) = lt_rates[ 1 ].
      ls_item-exch_rate   = ls_rate-exch_rate.
      ls_item-conv_amount = ls_item-orig_amount * ls_rate-exch_rate.

      " validation #3: high amount -> conformity warning
      IF ls_item-orig_amount >= gc_high_amount_limit.
        ls_item-status  = 'W'.
        ls_item-message = |Doc { ls_item-doc_id }: High-value conversion ({ ls_item-orig_amount } { ls_item-from_curr } -> { ls_item-conv_amount } { ls_item-to_curr }, rate date { ls_rate-rate_date }).|.
        lo_logger->log_error( ls_item-message ).
        es_summary-errors = es_summary-errors + 1.
      ELSE.
        ls_item-status  = 'S'.
        ls_item-message = |Doc { ls_item-doc_id }: Converted { ls_item-orig_amount } { ls_item-from_curr } -> { ls_item-conv_amount } { ls_item-to_curr } (rate { ls_rate-exch_rate }).|.
        lo_logger->log_error( ls_item-message ).
        es_summary-errors = es_summary-errors + 1.
      ENDIF.

      APPEND ls_item TO et_results.
    ENDLOOP.

    lo_logger->log_info( |Batch finished. Total: { es_summary-total }, OK: { es_summary-succeeded }, Warnings: { es_summary-warnings }, Errors: { es_summary-errors }.| ).

    es_summary-log_saved = lo_logger->save( ).

  ENDMETHOD.
ENDCLASS.
