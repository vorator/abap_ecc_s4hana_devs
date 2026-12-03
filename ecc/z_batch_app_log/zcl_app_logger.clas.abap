class ZCL_APP_LOGGER definition
  public
  final
  create public .

public section.
  METHODS constructor
    IMPORTING
      iv_object       TYPE balobj_d   DEFAULT 'ZBATCH_FX' " saves ZBATCH_FX object (at BALOBJ table, setup SLG0)
      iv_subobject    TYPE balsubobj  DEFAULT 'ZCONV_RUN' " saves ZCONV_RUN sub-object (at BALSUB, setup SLG0)
      iv_extnumber    TYPE balnrext   OPTIONAL            " saves a business ID
      iv_retain_days  TYPE i          DEFAULT 30.

  METHODS log_info
    IMPORTING
      iv_text TYPE string.

  METHODS log_warning
    IMPORTING
      iv_text TYPE string.

  METHODS log_error
    IMPORTING
      iv_text TYPE string.

  METHODS save
    RETURNING VALUE(rv_saved) TYPE abap_bool.

protected section.
private section.
  DATA mv_log_handle TYPE balloghndl.

  METHODS add_message
    IMPORTING
      iv_msgty      TYPE symsgty    " saves the severity (== to sy-msgty)
      iv_probclass  TYPE balprobcl  " saves the problem class
      iv_text       TYPE string.

ENDCLASS.



CLASS ZCL_APP_LOGGER IMPLEMENTATION.


  METHOD add_message.
    DATA: ls_msg TYPE bal_s_msg,  " meta & text of a sigle line
          lv_buf TYPE c LENGTH 200.

    IF mv_log_handle IS INITIAL.
      RETURN.
    ENDIF.

    lv_buf = iv_text.
    ls_msg-msgty      = iv_msgty.
    ls_msg-msgid      = '00'.
    ls_msg-msgno      = '398'.
    ls_msg-msgv1      = lv_buf+0(50).
    ls_msg-msgv2      = lv_buf+50(50).
    ls_msg-msgv3      = lv_buf+100(50).
    ls_msg-msgv4      = lv_buf+150(50).
    ls_msg-probclass  = iv_probclass.

    CALL FUNCTION 'BAL_LOG_MSG_ADD'
      EXPORTING
        i_log_handle  = mv_log_handle
        i_s_msg       = ls_msg
      EXCEPTIONS
        log_not_found     = 1
        msg_inconsistent  = 2
        log_is_full       = 3
        OTHERS            = 4.
    ENDMETHOD.


  METHOD constructor.
    DATA: ls_log TYPE bal_s_log.

    ls_log-object     = iv_object.
    ls_log-subobject  = iv_subobject.
    ls_log-extnumber  = iv_extnumber.
    ls_log-aldate_del = sy-datum + iv_retain_days.

    CALL FUNCTION 'BAL_LOG_CREATE'
      EXPORTING
        i_s_log                 = ls_log
      IMPORTING
        e_log_handle            = mv_log_handle
      EXCEPTIONS
        log_header_inconsistent = 1
        OTHERS                  = 2.

    IF sy-subrc <> 0.
      CLEAR mv_log_handle.
    ENDIF.
  ENDMETHOD.


  METHOD log_error.
    add_message(
      iv_msgty      = 'E'
      iv_probclass  = '1' " very important
      iv_text       = iv_text ).
  ENDMETHOD.


  METHOD log_info.
    add_message(
      iv_msgty      = 'I'
      iv_probclass  = '3' " medium
      iv_text       = iv_text ).
  ENDMETHOD.


  METHOD log_warning.
    add_message(
      iv_msgty      = 'W'
      iv_probclass  = '2' " important
      iv_text       = iv_text ).
  ENDMETHOD.


  METHOD save.
    DATA: lt_handles TYPE bal_t_logh. " table that saves log handles list

    IF mv_log_handle IS INITIAL.
      rv_saved = abap_false.
      RETURN.
    ENDIF.

    APPEND mv_log_handle TO lt_handles.

    CALL FUNCTION 'BAL_DB_SAVE'
      EXPORTING
        i_in_update_task  = abap_false
        i_save_all        = abap_false
        i_t_log_handle    = lt_handles
      EXCEPTIONS
        log_not_found     = 1
        save_not_allowed  = 2
        numbering_error   = 3
        OTHERS            = 4.

    rv_saved = xsdbool( sy-subrc = 0 ). " checks last success (stores XSDBOOLEAN)

  ENDMETHOD.
ENDCLASS.
