*&---------------------------------------------------------------------*
*& Report ZREP_ALV_FX_REPORT
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZREP_ALV_FX_REPORT.

DATA: gv_vendor TYPE ztb_ap_invoices-vendor_id,
      gv_curr   TYPE ztb_ap_invoices-currency,
      gv_status TYPE ztb_ap_invoices-status.

SELECTION-SCREEN BEGIN OF BLOCK b1 WITH FRAME TITLE TEXT-001.
  SELECT-OPTIONS: s_vendor FOR gv_vendor,
                  s_curr   FOR gv_curr,
                  s_status FOR gv_status.
SELECTION-SCREEN END OF BLOCK b1.

SELECTION-SCREEN BEGIN OF BLOCK b2 WITH FRAME TITLE TEXT-002.
  PARAMETERS p_layout TYPE slis_vari.
SELECTION-SCREEN END OF BLOCK b2.

AT SELECTION-SCREEN ON VALUE-REQUEST FOR p_layout.
  p_layout = zcl_alv_fx_report=>f4_layout( ).

START-OF-SELECTION.
  DATA(lo_report) = NEW zcl_alv_fx_report( ).
  lo_report->fetch_data(
    it_r_vendor = s_vendor[]
    it_r_curr   = s_curr[]
    it_r_status = s_status[] ).
  lo_report->display_alv( iv_layout = p_layout ).
