class ZCL_ORDER_MANAGER definition
  public
  final
  create public .

public section.
  TYPES:
    tt_headers TYPE STANDARD TABLE OF ztb_ord_hdr WITH EMPTY KEY.

  CONSTANTS:
    c_nr_object  TYPE inri-object         VALUE 'ZORD_NR',
    c_nr_range   TYPE inri-nrrangenr      VALUE '01',
    c_status_new TYPE ztb_ord_hdr-status  VALUE 'N',
    c_status_rel TYPE ztb_ord_hdr-status  VALUE 'R',
    c_status_can TYPE ztb_ord_hdr-status  VALUE 'C'.

  METHODS:
   create_order
    IMPORTING
      iv_vendor_id      TYPE ztb_ord_hdr-vendor_id
      iv_currency       TYPE waers
      it_items          TYPE ztt_ord_itm
      iv_simulate_err   TYPE abap_bool DEFAULT abap_false
    EXPORTING
      ev_order_id       TYPE zde_order_id
      ev_success        TYPE abap_bool
      ev_message        TYPE string,

  lock_order
    IMPORTING
      iv_order_id       TYPE zde_order_id
    EXPORTING
      ev_locked         TYPE abap_bool
      ev_message        TYPE string,

  unlock_order
    IMPORTING
      iv_order_id       TYPE zde_order_id,

  update_order_status
    IMPORTING
      iv_order_id       TYPE zde_order_id
      iv_new_status     TYPE ztb_ord_hdr-status
      iv_already_locked TYPE abap_bool DEFAULT abap_false
    EXPORTING
      ev_success        TYPE abap_bool
      ev_message        TYPE string,

  get_orders
    IMPORTING
      iv_status   TYPE ztb_ord_hdr-status OPTIONAL
      iv_max_rows TYPE i DEFAULT 100
    RETURNING
      VALUE(rt_headers) TYPE tt_headers.

protected section.
private section.
  METHODS:
    get_next_order_id
      EXPORTING
        ev_order_id TYPE zde_order_id
        ev_message  TYPE string.

ENDCLASS.



CLASS ZCL_ORDER_MANAGER IMPLEMENTATION.


  METHOD create_order.
    DATA: ls_header TYPE ztb_ord_hdr,
          lt_items  TYPE ztt_ord_itm,
          lv_item   TYPE numc4,
          lv_total  TYPE ztb_ord_hdr-total_amount.

    CLEAR: ev_order_id, ev_success, ev_message.

    IF iv_vendor_id IS INITIAL OR it_items IS INITIAL.
      ev_message = 'Validation failed: Vendor ID and at least one item are required.'.
      RETURN.
    ENDIF.

    get_next_order_id(
     IMPORTING
       ev_order_id  = DATA(lv_order_id)
       ev_message   = DATA(lv_nr_err) ).

    IF lv_order_id IS INITIAL.
      ev_message = lv_nr_err.
      RETURN.
    ENDIF.

    LOOP AT it_items INTO DATA(ls_item).
      lv_item = lv_item + 10.
      ls_item-mandt       = sy-mandt.
      ls_item-order_id    = lv_order_id.
      ls_item-item_no     = lv_item.
      ls_item-currency    = iv_currency.
      ls_item-net_amount  = ls_item-quantity * ls_item-unit_price.
      lv_total            = lv_total + ls_item-net_amount.
      APPEND ls_item TO lt_items.
    ENDLOOP.

    ls_header-mandt         = sy-mandt.
    ls_header-order_id      = lv_order_id.
    ls_header-vendor_id     = iv_vendor_id.
    ls_header-order_date    = sy-datum.
    ls_header-total_amount  = lv_total.
    ls_header-currency      = iv_currency.
    ls_header-status        = c_status_new.
    ls_header-created_by    = sy-uname.

    CALL FUNCTION 'Z_ORD_SAVE_UPDATE' IN UPDATE TASK
      EXPORTING
        is_header = ls_header
        it_items  = lt_items.

    IF iv_simulate_err = abap_true.
      ROLLBACK WORK.
      ev_order_id = lv_order_id.
      ev_success  = abap_false.
      ev_message  = |Simulated error: ROLLBACK WORK executed. Order { lv_order_id } was NOT persisted.|.
      RETURN.
    ENDIF.

    COMMIT WORK AND WAIT.
    IF sy-subrc = 0.
      ev_order_id = lv_order_id.
      ev_success  = abap_true.
      ev_message  = |Order { lv_order_id } created ({ lines( lt_items ) } items, Total: { lv_total } { iv_currency }).|.
    ELSE.
      ev_message  = |Update task failed during COMMIT WORK for order { lv_order_id } (check SM13).|.
    ENDIF.
  ENDMETHOD.


  METHOD get_next_order_id.
    CLEAR: ev_order_id, ev_message.

    CALL FUNCTION 'NUMBER_GET_NEXT'
      EXPORTING
        nr_range_nr             = c_nr_range
        object                  = c_nr_object
      IMPORTING
        number                  = ev_order_id
      EXCEPTIONS
        interval_not_found      = 1
        number_range_not_intern = 2
        object_not_found        = 3
        quantity_is_0           = 4
        quantity_is_not_1       = 5
        interval_overflow       = 6
        buffer_overflow         = 7
        OTHERS                  = 8.

    IF sy-subrc <> 0.
      ev_message = |SNRO error (sy-subrc = { sy-subrc }) for object { c_nr_object }.|.
    ENDIF.
  ENDMETHOD.


  METHOD get_orders.
    IF iv_status IS NOT INITIAL.
      SELECT *
        FROM ztb_ord_hdr
        WHERE status = @iv_status
        ORDER BY order_id DESCENDING
        INTO TABLE @rt_headers
        UP TO @iv_max_rows ROWS.
    ELSE.
      SELECT *
        FROM ztb_ord_hdr
        ORDER BY order_id DESCENDING
        INTO TABLE @rt_headers
        UP TO @iv_max_rows ROWS.
    ENDIF.
  ENDMETHOD.


  METHOD lock_order.
    CLEAR: ev_locked, ev_message.

    CALL FUNCTION 'ENQUEUE_EZ_ORD_HDR'
      EXPORTING
        mode_ztb_ord_hdr  = 'E'
        mode_ztb_ord_itm  = 'E'
        mandt             = sy-mandt
        order_id          = iv_order_id
        _scope            = '2'
      EXCEPTIONS
        foreign_lock      = 1
        system_failure    = 2
        OTHERS            = 3.

    CASE sy-subrc.
      WHEN 0.
        ev_locked   = abap_true.
        ev_message  = |Order { iv_order_id } locked exclusively (see SM12).|.
      WHEN 1.
        ev_locked   = abap_false.
        ev_message  = |FOREIGN_LOCK: Order { iv_order_id } is currently locked by user { sy-msgv1 }.|.
      WHEN OTHERS.
        ev_locked   = abap_false.
        ev_message  = |Lock system failure (sy-subrc = { sy-subrc }).|.
      ENDCASE.
  ENDMETHOD.


  METHOD unlock_order.
    CALL FUNCTION 'DEQUEUE_EZ_ORD_HDR'
      EXPORTING
        mode_ztb_ord_hdr  = 'E'
        mode_ztb_ord_itm  = 'E'
        mandt             = sy-mandt
        order_id          = iv_order_id.
  ENDMETHOD.


  METHOD update_order_status.
    CLEAR: ev_success, ev_message.

    IF iv_new_status <> c_status_new AND iv_new_status <> c_status_rel AND iv_new_status <> c_status_can.
      ev_message = |Invalid status '{ iv_new_status }'. Use N (New), R (Released) or C (Cancelled).|.
      RETURN.
    ENDIF.

    IF iv_already_locked = abap_false.
      lock_order(
        EXPORTING
          iv_order_id = iv_order_id
        IMPORTING
          ev_locked   = DATA(lv_locked)
          ev_message  = DATA(lv_lock_msg) ).

      IF lv_locked = abap_false.
        ev_message = lv_lock_msg.
        RETURN.
      ENDIF.
    ENDIF.

    SELECT SINGLE *
      FROM ztb_ord_hdr
      WHERE order_id = @iv_order_id
      INTO @DATA(ls_header).

    IF sy-subrc <> 0.
      IF iv_already_locked = abap_false.
        unlock_order( iv_order_id ).
      ENDIF.
      ev_message = |Order { iv_order_id } not found.|.
      RETURN.
    ENDIF.

    IF ls_header-status = c_status_can.
      IF iv_already_locked = abap_false.
        unlock_order( iv_order_id ).
      ENDIF.
      ev_message = |Order { iv_order_id } is already Cancelled and cannot be modified.|.
      RETURN.
    ENDIF.

    ls_header-status = iv_new_status.
    GET TIME STAMP FIELD ls_header-changed_at.

    CALL FUNCTION 'Z_ORD_SAVE_UPDATE' IN UPDATE TASK
      EXPORTING
        is_header = ls_header.

    COMMIT WORK AND WAIT.
    IF sy-subrc = 0.
      ev_success = abap_true.
      ev_message = |Order { iv_order_id } updated to status '{ iv_new_status }' (lock released).|.
    ELSE.
      ev_message = |Update task failed for order { iv_order_id } (check SM13).|.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
