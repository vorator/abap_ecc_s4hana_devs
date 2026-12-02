class ZCL_FX_RATE_MANAGER definition
  public
  final
  create public .

public section.
  METHODS sync_rates
    IMPORTING
      iv_base_curr  TYPE waers DEFAULT 'EUR'
      iv_test_run   TYPE abap_bool DEFAULT abap_false
    EXPORTING
      et_rates      TYPE zcl_fx_api_client=>tt_fx_rates
      ev_success    TYPE abap_bool
      ev_message    TYPE string.

protected section.
private section.
ENDCLASS.



CLASS ZCL_FX_RATE_MANAGER IMPLEMENTATION.


  METHOD sync_rates.
    DATA: lt_db_rates   TYPE STANDARD TABLE OF ztb_fx_rates WITH EMPTY KEY,
          ls_db_rate    TYPE ztb_fx_rates,
          lv_timestamp  TYPE timestampl,
          lv_http_start TYPE i.

    CLEAR: et_rates, ev_success, ev_message.

    " consume the external API using the dedicated HTTP client
    DATA(lo_client) = NEW zcl_fx_api_client( ).

    lo_client->fetch_rates(
      EXPORTING
        iv_base_curr    = iv_base_curr
      IMPORTING
        et_rates        = et_rates
        ev_success      = DATA(lv_fetch_ok)
        ev_http_status  = lv_http_start
        ev_message      = ev_message ).

    IF lv_fetch_ok = abap_false.
      RETURN.
    ENDIF.

    " prepare presistent records w/ timestamp UTC
    GET TIME STAMP FIELD lv_timestamp.

    LOOP AT et_rates INTO DATA(ls_rate).
      CLEAR ls_db_rate.
      ls_db_rate-base_curr    = ls_rate-base_curr.
      ls_db_rate-quote_curr   = ls_rate-quote_curr.
      ls_db_rate-rate_date    = ls_rate-rate_date.
      ls_db_rate-exch_rate    = ls_rate-exch_rate.
      ls_db_rate-synced_at    = lv_timestamp.
      APPEND ls_db_rate TO lt_db_rates.
    ENDLOOP.

    " table's atomic upsert
    MODIFY ztb_fx_rates FROM TABLE lt_db_rates.

    IF sy-subrc = 0.
      COMMIT WORK AND WAIT.
      ev_success = abap_true.
      ev_message = |Successfully persisted { sy-dbcnt } FX rates into ZTB_FX_RATES.|.
    ELSE.
      ROLLBACK WORK.
      ev_success = abap_false.
      ev_message = 'Database error while persisting FX rates into ZTB_FX_RATES.'.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
