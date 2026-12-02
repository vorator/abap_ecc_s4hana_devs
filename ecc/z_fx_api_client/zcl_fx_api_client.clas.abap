class ZCL_FX_API_CLIENT definition
  public
  final
  create public .

public section.
  TYPES: BEGIN OF ty_fx_rate,
    base_curr   TYPE waers,
    quote_curr  TYPE waers,
    rate_date   TYPE datum,
    exch_rate   TYPE zde_fx_rate,
    END OF ty_fx_rate,
    tt_fx_rates TYPE STANDARD TABLE OF ty_fx_rate WITH EMPTY KEY.

  CONSTANTS gc_destination TYPE rfcdest VALUE 'Z_FRANKFURTER_API'.

  METHODS fetch_rates
    IMPORTING
      iv_base_curr    TYPE waers DEFAULT 'EUR'
    EXPORTING
      et_rates        TYPE tt_fx_rates
      ev_success      TYPE abap_bool
      ev_http_status  TYPE i
      ev_message      TYPE string.

protected section.
private section.
  TYPES: BEGIN OF ty_raw_rate,
    date    TYPE string,
    base    TYPE string,
    quote   TYPE string,
    rate    TYPE decfloat34,
    END OF ty_raw_rate,
    tt_raw_rates TYPE STANDARD TABLE OF ty_raw_rate WITH EMPTY KEY.

ENDCLASS.



CLASS ZCL_FX_API_CLIENT IMPLEMENTATION.


  METHOD fetch_rates.
    DATA: lo_client   TYPE REF TO if_http_client,
          lt_raw      TYPE tt_raw_rates,
          ls_rate     TYPE ty_fx_rate,
          lv_err_code TYPE sysubrc,
          lv_err_text TYPE string,
          lv_reason   TYPE string.

    CLEAR: et_rates, ev_success, ev_http_status, ev_message.

    DATA(lv_base) = CONV waers( to_upper( iv_base_curr ) ).
    IF lv_base IS INITIAL.
      lv_base = 'EUR'.
    ENDIF.

    " client http instance from the destination SM59
    cl_http_client=>create_by_destination(
      EXPORTING
        destination                = gc_destination
      IMPORTING
        client                    = lo_client
      EXCEPTIONS
        argument_not_found        = 1
        destination_not_found     = 2
        destination_no_authority  = 3
        plugin_not_active         = 4
        internal_error            = 5
        OTHERS                    = 6 ).

    IF sy-subrc <> 0.
      ev_message = |Failed to create HTTP client for destination { gc_destination } (rc={ sy-subrc }).|.
      RETURN.
    ENDIF.

    " avoids authentication pop-ups
    lo_client->propertytype_logon_popup = lo_client->co_disabled.

    " build the URI keeping the path prefix DM59 + /rates?base=<currency>
    DATA(lv_uri) = lo_client->request->get_header_field( '~request_uri' ).
    IF lv_uri NS '/rates'.
      lv_uri = |{ lv_uri }/rates|.
    ENDIF.
    lv_uri = |{ lv_uri }?base={ lv_base }|.

    cl_http_utility=>set_request_uri(
      request = lo_client->request
      uri     = lv_uri ).

    lo_client->request->set_method( if_http_request=>co_request_method_get ).
    lo_client->request->set_header_field( name = 'Accept' value = 'aplication/json' ).

    " send request and get an answer
    lo_client->send(
      EXCEPTIONS
        http_communication_failure  = 1
        http_invalid_state          = 2
        http_processing_failed      = 3
        http_invalid_timeout        = 4
        OTHERS                      = 5 ).

    IF sy-subrc <> 0.
      lo_client->get_last_error( IMPORTING code = lv_err_code message = lv_err_text ).
      lo_client->close( ).
      ev_message = |HTTP send failed ({ lv_err_code }): { lv_err_text }|.
      RETURN.
    ENDIF.

    lo_client->receive(
      EXCEPTIONS
        http_communication_failure = 1
        http_invalid_state         = 2
        http_processing_failed    = 3
        OTHERS                     = 4 ).

    IF sy-subrc <> 0.
      lo_client->get_last_error( IMPORTING code = lv_err_code message = lv_err_text ).
      lo_client->close( ).
      ev_message = |HTTP receive failed ({ lv_err_code }): { lv_err_text }|.
      RETURN.
    ENDIF.

    " read the status and body's response and free the ICM connection
    lo_client->response->get_status(
      IMPORTING
        code    = ev_http_status
        reason  = lv_reason ).

    DATA(lv_json) = lo_client->response->get_cdata( ).
    lo_client->close( ).

    IF ev_http_status <> 200.
      ev_message = |API resturned HTTP { ev_http_status } ({ lv_reason }): { lv_json }|.
      RETURN.
    ENDIF.

    IF lv_json IS INITIAL.
      ev_message = 'API re~turned an empty response body.'.
      RETURN.
    ENDIF.

    " deserialize json array into ABAP structure
    /ui2/cl_json=>deserialize(
      EXPORTING
        json        = lv_json
      CHANGING
        data        = lt_raw ).

    IF lt_raw IS INITIAL.
      ev_message = 'No exchange rates could be parsed from JSON response.'.
      RETURN.
    ENDIF.

    " validate and map
    LOOP AT lt_raw INTO DATA(ls_raw).
      ls_raw-base  = to_upper( condense( ls_raw-base ) ).
      ls_raw-quote = to_upper( condense( ls_raw-quote ) ).
      REPLACE ALL OCCURRENCES OF '-' IN ls_raw-date WITH ''.

      IF strlen( ls_raw-base ) > 5 OR strlen( ls_raw-quote ) > 5.
        CONTINUE.
      ENDIF.

      IF strlen( ls_raw-date ) <> 8 OR NOT ( ls_raw-date CO '0123456789' ).
        CONTINUE.
      ENDIF.

      IF ls_raw-rate <= 0.
        CONTINUE.
      ENDIF.

      CLEAR ls_rate.
      ls_rate-base_curr  = ls_raw-base.
      ls_rate-quote_curr = ls_raw-quote.
      ls_rate-rate_date  = ls_raw-date.
      ls_rate-exch_rate  = ls_raw-rate.
      APPEND ls_rate TO et_rates.
    ENDLOOP.

    IF et_rates IS INITIAL.
      "ev_message = 'Parsed JSON contained no valid rate entries.'.
      DATA(ls_first) = lt_raw[ 1 ].
      DATA(lv_sample) = substring( val = lv_json len = nmin( val1 = 120 val2 = strlen( lv_json ) ) ).
      ev_message = |Rows={ lines( lt_raw ) } \| d={ ls_first-date } b={ ls_first-base } q={ ls_first-quote } r={ ls_first-rate } \| { lv_sample }|.
      RETURN.
    ENDIF.

    ev_success = abap_true.
    ev_message = |Successfully fetched { lines( et_rates ) } FX rates for base { lv_base }.|.

  ENDMETHOD.
ENDCLASS.
