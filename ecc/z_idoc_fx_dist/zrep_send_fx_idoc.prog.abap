*&---------------------------------------------------------------------*
*& Report ZREP_SEND_FX_IDOC
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZREP_SEND_FX_IDOC.

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME.
  PARAMETERS:
  p_base  TYPE waers      DEFAULT 'EUR'         OBLIGATORY,
  p_date  TYPE datum,
  p_rcv   TYPE edi_rcvprn DEFAULT 'ZEXT_SUB01'  OBLIGATORY.
SELECTION-SCREEN END OF BLOCK b1.

START-OF-SELECTION.
 DATA(lo_sender) = NEW zcl_idoc_fx_sender( ).

 DATA(ls_result) = lo_sender->send_fx_rates(
  iv_base_curr  = p_base
  iv_rate_date  = p_date
  iv_receiver   = p_rcv ).

 WRITE: / '=== FX Rates Outbound IDoc Dispatch ==='.
 ULINE.

 IF ls_result-success = abap_true.
   WRITE:   / 'Status       :', ls_result-status,
            / 'IDoc Number  :', |{ ls_result-docnum ALPHA = OUT }|,
            / 'Ref. Date    :', ls_result-ref_date DD/MM/YYYY,
            / 'Items Sent   :', ls_result-items_sent LEFT-JUSTIFIED,
            / 'Receiver     :', p_rcv,
            / 'Message      :', ls_result-message.
 ELSE.
   WRITE:   / 'Dispatch Failed!',
            / 'Details      :', ls_result-message.
 ENDIF.
