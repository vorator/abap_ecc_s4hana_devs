*&---------------------------------------------------------------------*
*& Report ZREP_ORDER_MANAGER
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZREP_ORDER_MANAGER.
SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  PARAMETERS: rb_cre RADIOBUTTON GROUP g1 DEFAULT 'X',
              rb_upd RADIOBUTTON GROUP g1,
              rb_rbk RADIOBUTTON GROUP g1,
              rb_lst RADIOBUTTON GROUP g1.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS: p_vendor TYPE ztb_ord_hdr-vendor_id DEFAULT 'V10001',
              p_curr   TYPE waers                 DEFAULT 'EUR'.
SELECTION-SCREEN END OF BLOCK b2.

SELECTION-SCREEN BEGIN OF BLOCK b3 WITH FRAME TITLE TEXT-003.
  PARAMETERS: p_ordid  TYPE zde_order_id,
              p_status TYPE ztb_ord_hdr-status,
              p_hold   AS CHECKBOX DEFAULT 'X',
              p_max    TYPE i      DEFAULT 50.
SELECTION-SCREEN END OF BLOCK b3.

START-OF-SELECTION.
  DATA(lo_mgr) = NEW zcl_order_manager( ).
  DATA: lv_order_id TYPE zde_order_id,
        lv_ok       TYPE abap_bool,
        lv_msg      TYPE string.

  CASE abap_true.
    WHEN rb_cre OR rb_rbk.
      DATA(lt_items) = VALUE ztt_ord_itm(
        ( material_desc = 'Industrial Server Rack 42U' quantity = 2 unit = 'EA' unit_price = '1450.00' )
        ( material_desc = 'Fiber Optic Patch Panel'    quantity = 5 unit = 'EA' unit_price = '120.50'  )
        ( material_desc = 'UPS Redundant Power Supply' quantity = 1 unit = 'EA' unit_price = '890.00'  )
      ).

      lo_mgr->create_order(
        EXPORTING
          iv_vendor_id    = p_vendor
          iv_currency     = p_curr
          it_items        = lt_items
          iv_simulate_err = rb_rbk
        IMPORTING
          ev_order_id     = lv_order_id
          ev_success      = lv_ok
          ev_message      = lv_msg ).

      WRITE: / lv_msg.

    WHEN rb_upd.
      IF p_ordid IS INITIAL.
        MESSAGE 'Please enter an Order ID to update.' TYPE 'S' DISPLAY LIKE 'E'.
        RETURN.
      ENDIF.

      IF p_hold = abap_true.
        lo_mgr->lock_order(
          EXPORTING
            iv_order_id = p_ordid
          IMPORTING
            ev_locked   = DATA(lv_locked)
            ev_message  = DATA(lv_lock_msg) ).

        IF lv_locked = abap_false.
          WRITE: / lv_lock_msg.
          RETURN.
        ENDIF.

        DATA lv_ans TYPE c LENGTH 1.
        CALL FUNCTION 'POPUP_TO_CONFIRM'
          EXPORTING
            titlebar              = 'Active Lock - Check SM12'
            text_question         = |Order { p_ordid } is LOCKED. Check SM12 or test a 2nd session now. Proceed with update?|
            text_button_1         = 'Save & Release'
            text_button_2         = 'Cancel & Unlock'
            display_cancel_button = abap_false
          IMPORTING
            answer                = lv_ans.

        IF lv_ans <> '1'.
          lo_mgr->unlock_order( p_ordid ).
          WRITE: / |Update cancelled. Lock explicitly released for order { p_ordid }.|.
          RETURN.
        ENDIF.
      ENDIF.

      lo_mgr->update_order_status(
        EXPORTING
          iv_order_id       = p_ordid
          iv_new_status     = p_status
          iv_already_locked = p_hold
        IMPORTING
          ev_success        = lv_ok
          ev_message        = lv_msg ).

      IF lv_ok = abap_false AND p_hold = abap_true.
        lo_mgr->unlock_order( p_ordid ).
      ENDIF.

      WRITE: / lv_msg.

    WHEN rb_lst.
      DATA(lt_orders) = lo_mgr->get_orders(
        iv_status   = p_status
        iv_max_rows = p_max ).

      IF lt_orders IS INITIAL.
        MESSAGE 'No orders found.' TYPE 'S' DISPLAY LIKE 'W'.
        RETURN.
      ENDIF.

      TRY.
          cl_salv_table=>factory(
            IMPORTING r_salv_table = DATA(lo_alv)
            CHANGING  t_table      = lt_orders ).
          lo_alv->get_functions( )->set_all( abap_true ).
          lo_alv->get_columns( )->set_optimize( abap_true ).
          lo_alv->display( ).
        CATCH cx_salv_error INTO DATA(lx_err).
          MESSAGE lx_err->get_text( ) TYPE 'E'.
      ENDTRY.
  ENDCASE.
