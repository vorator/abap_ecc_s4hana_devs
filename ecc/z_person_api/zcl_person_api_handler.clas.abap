class ZCL_PERSON_API_HANDLER definition
  public
  final
  create public .

public section.
  INTERFACES if_http_extension.

protected section.
private section.
  TYPES: BEGIN OF ty_message_response,
    message TYPE string,
    END OF ty_message_response.

  METHODS handle_get
    IMPORTING
      io_server   TYPE REF TO if_http_server
      io_manager  TYPE REF TO zcl_person_manager.

  METHODS handle_post
    IMPORTING
      io_server   TYPE REF TO if_http_server
      io_manager  TYPE REF TO zcl_person_manager.

  METHODS send_json_response
    IMPORTING
      io_server   TYPE REF TO if_http_server
      iv_code     TYPE i
      iv_reason  TYPE string
      iv_json     TYPE string.

ENDCLASS.



CLASS ZCL_PERSON_API_HANDLER IMPLEMENTATION.


  METHOD handle_get.
    DATA: lv_nif    TYPE zde_pers_nif,
          ls_person TYPE zcl_person_manager=>ty_person,
          lv_found  TYPE abap_bool,
          ls_msg    TYPE ty_message_response.

    " reads the nif parameter from thr URL
    DATA(lv_nif_param) = io_server->request->get_form_field( 'nif' ).

    IF lv_nif_param IS INITIAL.
      ls_msg-message = 'Query parameter "nif" is required.'.
      send_json_response(
        io_server = io_server
        iv_code   = 400
        iv_reason = 'Bad Request'
        iv_json   = /ui2/cl_json=>serialize(
                      data        = ls_msg
                      pretty_name = /ui2/cl_json=>pretty_mode-low_case ) ).
      RETURN.
    ENDIF.

    lv_nif = lv_nif_param.

    io_manager->get_person(
      EXPORTING
        iv_nif  = lv_nif
      IMPORTING
        es_person = ls_person
        ev_found =  lv_found ).

    IF lv_found = abap_true.
      send_json_response(
        io_server = io_server
        iv_code   = 200
        iv_reason = 'OK'
        iv_json   = /ui2/cl_json=>serialize(
                      data        = ls_person
                      pretty_name = /ui2/cl_json=>pretty_mode-low_case ) ).
    ELSE.
      ls_msg-message = |Person with NIF { lv_nif } not found.|.
      send_json_response(
        io_server = io_server
        iv_code   = 404
        iv_reason = 'Not Found'
        iv_json   = /ui2/cl_json=>serialize(
                      data        = ls_msg
                      pretty_name = /ui2/cl_json=>pretty_mode-low_case ) ).
    ENDIF.
  ENDMETHOD.


  METHOD handle_post.
    DATA: ls_person     TYPE zcl_person_manager=>ty_person,
          lv_success    TYPE abap_bool,
          lv_error_code TYPE string,
          lv_message    TYPE string,
          ls_msg        TYPE ty_message_response,
          lv_http_code  TYPE i,
          lv_reason     TYPE string.

    DATA(lv_body) = io_server->request->get_cdata( ).

    IF lv_body IS INITIAL.
      ls_msg-message = 'Request body cannot be empty.'.
      send_json_response(
        io_server = io_server
        iv_code   = 400
        iv_reason = 'Bad Request'
        iv_json   = /ui2/cl_json=>serialize(
                      data        = ls_msg
                      pretty_name = /ui2/cl_json=>pretty_mode-low_case ) ).
      RETURN.
    ENDIF.

    " converts json -> abap structure
    /ui2/cl_json=>deserialize(
      EXPORTING
        json        = lv_body
        pretty_name = /ui2/cl_json=>pretty_mode-low_case
      CHANGING
        data        = ls_person ).

    " calls the business logic layer
    io_manager->create_person(
      EXPORTING
        is_person     = ls_person
      IMPORTING
        ev_success    = lv_success
        ev_error_code = lv_error_code
        ev_message    = lv_message ).

    ls_msg-message = lv_message.

    IF lv_success = abap_true.
      send_json_response(
        io_server = io_server
        iv_code   = 201
        iv_reason = 'Created'
        iv_json   = /ui2/cl_json=>serialize(
                      data        = ls_msg
                      pretty_name = /ui2/cl_json=>pretty_mode-low_case ) ).
      RETURN.
    ENDIF.

    " translates the busines codes to http codes
    CASE lv_error_code.
      WHEN zcl_person_manager=>gc_err_validation.
        lv_http_code  = 400.
        lv_reason     = 'Bad Request'.
      WHEN zcl_person_manager=>gc_err_duplicate.
        lv_http_code  = 409.
        lv_reason     = 'Conflict'.
      WHEN zcl_person_manager=>gc_err_locked.
        lv_http_code  = 423.
        lv_reason     = 'Locked'.
      WHEN OTHERS.
        lv_http_code  = 500.
        lv_reason     = 'Internal Server Error'.
      ENDCASE.

      send_json_response(
      io_server = io_server
      iv_code   = lv_http_code
      iv_reason = lv_reason
      iv_json   = /ui2/cl_json=>serialize(
                    data        = ls_msg
                    pretty_name = /ui2/cl_json=>pretty_mode-low_case ) ).

  ENDMETHOD.


  METHOD if_http_extension~handle_request.
    DATA(lo_manager)  = NEW zcl_person_manager( ).
    DATA(lv_method)   = server->request->get_method( ).

    CASE lv_method.
      WHEN 'GET'.
        handle_get( io_server   = server
                    io_manager  = lo_manager ).

      WHEN 'POST'.
        handle_post( io_server   = server
                     io_manager  = lo_manager ).

      WHEN OTHERS.
        DATA(ls_err) = VALUE ty_message_response(
        message = |Method { lv_method } not allowed. Use GET or POST.| ).

        send_json_response(
          io_server   = server
          iv_code     = 405
          iv_reason  = 'Method not allowed'
          iv_json     = /ui2/cl_json=>serialize(
                          data        = ls_err
                          pretty_name = /ui2/cl_json=>pretty_mode-low_case ) ).
      ENDCASE.
  ENDMETHOD.


  METHOD send_json_response.
    io_server->response->set_header_field(
  name  = 'Content-Type'
  value = 'application/json; charset=utf-8' ).

  io_server->response->set_status(
    code   = iv_code
    reason = iv_reason ).

  io_server->response->set_cdata( iv_json ).
  ENDMETHOD.
ENDCLASS.
