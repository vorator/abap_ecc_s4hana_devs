*&---------------------------------------------------------------------*
*& Report ZREP_SEED_AP_INVOICES
*&---------------------------------------------------------------------*
*&
*&---------------------------------------------------------------------*
REPORT ZREP_SEED_AP_INVOICES.

DATA: lt_invoices TYPE STANDARD TABLE OF ztb_ap_invoices WITH EMPTY KEY,
      lv_today    TYPE datum.

lv_today = sy-datum.

lt_invoices = VALUE #(
  " Vendor 1: Atlantic Tech GmbH (EUR / USD)
  ( invoice_id = 'INV-202601' vendor_id = 'V10001' vendor_name = 'Atlantic Tech GmbH'
    invoice_date = lv_today - 45 due_date = lv_today - 15 amount = '12500.00' currency = 'EUR' status = 'O' )
  ( invoice_id = 'INV-202602' vendor_id = 'V10001' vendor_name = 'Atlantic Tech GmbH'
    invoice_date = lv_today - 30 due_date = lv_today + 15 amount = '8400.50'  currency = 'EUR' status = 'P' )
  ( invoice_id = 'INV-202603' vendor_id = 'V10001' vendor_name = 'Atlantic Tech GmbH'
    invoice_date = lv_today - 10 due_date = lv_today + 20 amount = '15200.00' currency = 'USD' status = 'O' )

  " Vendor 2: Thames Cloud Ltd (GBP / EUR)
  ( invoice_id = 'INV-202604' vendor_id = 'V10002' vendor_name = 'Thames Cloud Ltd'
    invoice_date = lv_today - 50 due_date = lv_today - 20 amount = '9800.00'  currency = 'GBP' status = 'O' )
  ( invoice_id = 'INV-202605' vendor_id = 'V10002' vendor_name = 'Thames Cloud Ltd'
    invoice_date = lv_today - 25 due_date = lv_today + 5  amount = '4350.75'  currency = 'GBP' status = 'P' )
  ( invoice_id = 'INV-202606' vendor_id = 'V10002' vendor_name = 'Thames Cloud Ltd'
    invoice_date = lv_today - 15 due_date = lv_today + 15 amount = '6100.00'  currency = 'EUR' status = 'B' )

  " Vendor 3: Alpine Logistics AG (CHF / EUR)
  ( invoice_id = 'INV-202607' vendor_id = 'V10003' vendor_name = 'Alpine Logistics AG'
    invoice_date = lv_today - 40 due_date = lv_today - 10 amount = '18750.00' currency = 'CHF' status = 'O' )
  ( invoice_id = 'INV-202608' vendor_id = 'V10003' vendor_name = 'Alpine Logistics AG'
    invoice_date = lv_today - 20 due_date = lv_today + 10 amount = '7200.25'  currency = 'CHF' status = 'P' )
  ( invoice_id = 'INV-202609' vendor_id = 'V10003' vendor_name = 'Alpine Logistics AG'
    invoice_date = lv_today - 5  due_date = lv_today + 25 amount = '3900.00'  currency = 'EUR' status = 'O' )

  " Vendor 4: Pacific Data Corp (USD / GBP)
  ( invoice_id = 'INV-202610' vendor_id = 'V10004' vendor_name = 'Pacific Data Corp'
    invoice_date = lv_today - 60 due_date = lv_today - 30 amount = '22400.00' currency = 'USD' status = 'B' )
  ( invoice_id = 'INV-202611' vendor_id = 'V10004' vendor_name = 'Pacific Data Corp'
    invoice_date = lv_today - 18 due_date = lv_today + 12 amount = '11650.00' currency = 'USD' status = 'P' )
  ( invoice_id = 'INV-202612' vendor_id = 'V10004' vendor_name = 'Pacific Data Corp'
    invoice_date = lv_today - 8  due_date = lv_today + 22 amount = '5400.00'  currency = 'GBP' status = 'O' )
).

MODIFY ztb_ap_invoices FROM TABLE lt_invoices.

IF sy-subrc = 0.
  COMMIT WORK AND WAIT.
  WRITE: / |Seed completed: { lines( lt_invoices ) } invoices saved to ZTB_AP_INVOICES.|.
ELSE.
  ROLLBACK WORK.
  WRITE: / 'Error saving seed data to ZTB_AP_INVOICES.'.
ENDIF.
