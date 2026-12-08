FUNCTION Z_ORD_SAVE_UPDATE.
*"----------------------------------------------------------------------
*"*"Update Function Module:
*"
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(IS_HEADER) TYPE  ZTB_ORD_HDR
*"     VALUE(IT_ITEMS) TYPE  ZTT_ORD_ITM OPTIONAL
*"----------------------------------------------------------------------

DATA lv_msg TYPE string.

MODIFY ztb_ord_hdr FROM is_header.
IF sy-subrc <> 0.
  lv_msg = |DB error saving order header { is_header-order_id }|.
  MESSAGE lv_msg TYPE 'A'.
ENDIF.

IF it_items IS NOT INITIAL.
  MODIFY ztb_ord_itm FROM TABLE it_items.
  IF sy-subrc <> 0.
    lv_msg = |DB error saving items for order { is_header-order_id }|.
    MESSAGE lv_msg TYPE 'A'.
  ENDIF.
ENDIF.

ENDFUNCTION.
