class ZCL_ALV_FX_REPORT definition
  public
  final
  create public .

public section.
  TYPES:
    ty_r_vendor TYPE RANGE OF ztb_ap_invoices-vendor_id,
    ty_r_curr   TYPE RANGE OF ztb_ap_invoices-currency,
    ty_r_status TYPE RANGE OF ztb_ap_invoices-status,

    BEGIN OF ty_summary,
      status_icon TYPE icon_d,
      vendor_id   TYPE ztb_ap_invoices-vendor_id,
      vendor_name TYPE ztb_ap_invoices-vendor_name,
      currency    TYPE ztb_ap_invoices-currency,
      inv_count   TYPE i,
      overdue_cnt TYPE i,
      amount_doc  TYPE ztb_ap_invoices-amount,
      exch_rate   TYPE zde_fx_rate,
      amount_eur  TYPE ztb_ap_invoices-amount,
      base_curr   TYPE waers,
      t_color     TYPE lvc_t_scol,
      END OF ty_summary,

    tt_summary TYPE TABLE OF ty_summary WITH EMPTY KEY.

  CONSTANTS:
    c_base_curr  TYPE waers  VALUE 'EUR',
    c_icon_ok    TYPE icon_d VALUE '@08@', " green
    c_icon_warn  TYPE icon_d VALUE '@09@', " yellow
    c_icon_err   TYPE icon_d VALUE '@0A@', " red
    c_col_yellow TYPE i      VALUE 3,
    c_col_red    TYPE i      VALUE 6.

  METHODS:
    fetch_data
      IMPORTING
        it_r_vendor TYPE ty_r_vendor
        it_r_curr   TYPE ty_r_curr
        it_r_status TYPE ty_r_status,

    display_alv
      IMPORTING
        iv_layout TYPE slis_vari OPTIONAL.

  CLASS-METHODS f4_layout
    RETURNING VALUE(rv_layout) TYPE slis_vari.

protected section.
private section.
  DATA:
    mt_summary  TYPE tt_summary,
    mt_r_status TYPE ty_r_status,
    mv_fx_date  TYPE datum,
    mo_alv      TYPE REF TO cl_salv_table.

  METHODS:
    configure_columns
      IMPORTING io_alv TYPE REF TO cl_salv_table,

    build_header
      RETURNING VALUE(ro_header) TYPE REF TO cl_salv_form_element,

    on_link_click
      FOR EVENT link_click OF cl_salv_events_table
      IMPORTING row column.

ENDCLASS.



CLASS ZCL_ALV_FX_REPORT IMPLEMENTATION.


  METHOD build_header.
    DATA: lv_total_inv TYPE i,
          lv_total_ovd TYPE i,
          lv_total_eur TYPE ztb_ap_invoices-amount.

    LOOP AT mt_summary INTO DATA(ls_row).
      lv_total_inv = lv_total_inv + ls_row-inv_count.
      lv_total_ovd = lv_total_ovd + ls_row-overdue_cnt.
      lv_total_eur = lv_total_eur + ls_row-amount_eur.
    ENDLOOP.

    DATA(lo_grid) = NEW cl_salv_form_layout_grid( ).
    lo_grid->create_header_information(
      row    = 1
      column = 1
      text   = 'AP Invoices - FX Exposure Summary' ).

    lo_grid->create_label( row = 2 column = 1 text = 'FX Rate Date:' ).
    lo_grid->create_text(  row = 2 column = 2 text = |{ mv_fx_date DATE = USER }| ).

    lo_grid->create_label( row = 3 column = 1 text = 'Invoices / Overdue:' ).
    lo_grid->create_text(  row = 3 column = 2 text = |{ lv_total_inv } total ({ lv_total_ovd } overdue)| ).

    lo_grid->create_label( row = 4 column = 1 text = 'Total Exposure:' ).
    lo_grid->create_text(  row = 4 column = 2 text = |{ lv_total_eur NUMBER = USER } { c_base_curr }| ).

    ro_header = lo_grid.
  ENDMETHOD.


  METHOD configure_columns.
    DATA(lo_cols) = io_alv->get_columns( ).
    lo_cols->set_optimize( abap_true ).

    TRY.
        lo_cols->set_color_column( 'T_COLOR' ).

        " Semáforo (ícone centrado)
        DATA(lo_icon) = CAST cl_salv_column_table( lo_cols->get_column( 'STATUS_ICON' ) ).
        lo_icon->set_icon( abap_true ).
        lo_icon->set_alignment( if_salv_c_alignment=>centered ).
        lo_icon->set_short_text( 'Sts' ).
        lo_icon->set_medium_text( 'Status' ).
        lo_icon->set_long_text( 'Status' ).

        " Vendor ID como link clicável (Hotspot)
        DATA(lo_vnd) = CAST cl_salv_column_table( lo_cols->get_column( 'VENDOR_ID' ) ).
        lo_vnd->set_cell_type( if_salv_c_cell_type=>hotspot ).
        lo_vnd->set_short_text( 'Vendor' ).
        lo_vnd->set_medium_text( 'Vendor ID' ).
        lo_vnd->set_long_text( 'Vendor ID' ).

        DATA(lo_col) = lo_cols->get_column( 'VENDOR_NAME' ).
        lo_col->set_short_text( 'Name' ).
        lo_col->set_medium_text( 'Vendor Name' ).
        lo_col->set_long_text( 'Vendor Name' ).

        lo_col = lo_cols->get_column( 'INV_COUNT' ).
        lo_col->set_short_text( 'Inv.' ).
        lo_col->set_medium_text( 'Invoices' ).
        lo_col->set_long_text( 'Invoice Count' ).

        lo_col = lo_cols->get_column( 'OVERDUE_CNT' ).
        lo_col->set_short_text( 'Overdue' ).
        lo_col->set_medium_text( 'Overdue Inv.' ).
        lo_col->set_long_text( 'Overdue Invoices' ).

        lo_col = lo_cols->get_column( 'AMOUNT_DOC' ).
        lo_col->set_currency_column( 'CURRENCY' ).
        lo_col->set_short_text( 'Doc.Amt' ).
        lo_col->set_medium_text( 'Amount (Doc)' ).
        lo_col->set_long_text( 'Total Amount (Doc. Currency)' ).

        lo_col = lo_cols->get_column( 'AMOUNT_EUR' ).
        lo_col->set_currency_column( 'BASE_CURR' ).
        lo_col->set_short_text( 'EUR Amt' ).
        lo_col->set_medium_text( 'Amount (EUR)' ).
        lo_col->set_long_text( 'Converted Amount (EUR)' ).

        lo_col = lo_cols->get_column( 'BASE_CURR' ).
        lo_col->set_short_text( 'Base' ).
        lo_col->set_medium_text( 'Base Curr.' ).
        lo_col->set_long_text( 'Base Currency' ).

      CATCH cx_salv_error.
        " Mantém configuração padrão caso alguma coluna falhe
    ENDTRY.
  ENDMETHOD.


  METHOD display_alv.
    IF mt_summary IS INITIAL.
      MESSAGE 'No invoices found for the selected criteria.' TYPE 'S' DISPLAY LIKE 'W'.
      RETURN.
    ENDIF.

    TRY.
        cl_salv_table=>factory(
          IMPORTING r_salv_table = mo_alv
          CHANGING  t_table      = mt_summary ).

        mo_alv->get_functions( )->set_all( abap_true ).

        DATA(lo_disp) = mo_alv->get_display_settings( ).
        lo_disp->set_striped_pattern( abap_true ).
        lo_disp->set_list_header( 'AP Invoices - Multi-Currency FX Summary' ).

        configure_columns( mo_alv ).
        mo_alv->set_top_of_list( build_header( ) ).

        " Persistência de layouts (variantes de visualização)
        DATA(lo_layout) = mo_alv->get_layout( ).
        lo_layout->set_key( VALUE salv_s_layout_key( report = sy-cprog ) ).
        lo_layout->set_save_restriction( if_salv_c_layout=>restrict_none ).
        lo_layout->set_default( abap_true ).
        IF iv_layout IS NOT INITIAL.
          lo_layout->set_initial_layout( iv_layout ).
        ENDIF.

        " Totais gerais
        DATA(lo_aggr) = mo_alv->get_aggregations( ).
        lo_aggr->add_aggregation( columnname = 'INV_COUNT'   aggregation = if_salv_c_aggregation=>total ).
        lo_aggr->add_aggregation( columnname = 'OVERDUE_CNT' aggregation = if_salv_c_aggregation=>total ).
        lo_aggr->add_aggregation( columnname = 'AMOUNT_EUR'  aggregation = if_salv_c_aggregation=>total ).

        " Ordenação e subtotais por Fornecedor
        DATA(lo_sorts) = mo_alv->get_sorts( ).
        lo_sorts->add_sort( columnname = 'VENDOR_ID' subtotal = abap_true ).
        lo_sorts->add_sort( columnname = 'CURRENCY' ).

        " Evento de drill-down ao clicar no Vendor ID
        DATA(lo_events) = mo_alv->get_event( ).
        SET HANDLER on_link_click FOR lo_events.

        mo_alv->display( ).

      CATCH cx_salv_error INTO DATA(lx_err).
        MESSAGE lx_err->get_text( ) TYPE 'E'.
    ENDTRY.
  ENDMETHOD.


  METHOD f4_layout.
    DATA(ls_key) = VALUE salv_s_layout_key( report = sy-cprog ).
    DATA(ls_layout) = cl_salv_layout_service=>f4_layouts(
      s_key     = ls_key
      restrict  = if_salv_c_layout=>restrict_none ).
    rv_layout = ls_layout-layout.
  ENDMETHOD.


  METHOD fetch_data.
    CLEAR: mt_summary, mv_fx_date.
    mt_r_status = it_r_status.

    " last rate date (EUR based)
    SELECT MAX( rate_date )
      FROM ztb_fx_rates
      WHERE base_curr = @c_base_curr
      INTO @mv_fx_date.

    SELECT quote_curr, exch_rate
      FROM ztb_fx_rates
      WHERE base_curr = @c_base_curr AND rate_date = @mv_fx_date
      INTO TABLE @DATA(lt_rates).

    " agregation by vendor and currency
    SELECT vendor_id, vendor_name, currency, count( * ) AS inv_count, SUM( amount ) AS total_amount
      FROM ztb_ap_invoices
      WHERE vendor_id IN @it_r_vendor AND currency IN @it_r_curr AND status IN @it_r_status
      GROUP BY vendor_id, vendor_name, currency
      ORDER BY vendor_id, currency
      INTO TABLE @DATA(lt_agg).

    " count open/due invoices
    SELECT vendor_id, currency, count( * ) AS overdue_cnt
      FROM ztb_ap_invoices
      WHERE vendor_id IN @it_r_vendor
        AND currency  IN @it_r_curr
        AND status    IN @it_r_status
        AND status    = 'O'
        AND due_date  < @sy-datum
      GROUP BY vendor_id, currency
      INTO TABLE @DATA(lt_overdue).

    " currency conversion (1 EUR = EXCH_RATE QUOTE_CURR) + colors
    LOOP AT lt_agg INTO DATA(ls_agg).
      DATA(ls_out)  = VALUE ty_summary(
        vendor_id   = ls_agg-vendor_id
        vendor_name = ls_agg-vendor_name
        currency    = ls_agg-currency
        inv_count   = ls_agg-inv_count
        amount_doc  = ls_agg-total_amount
        base_curr   = c_base_curr ).

      READ TABLE lt_overdue INTO DATA(ls_ovd)
        WITH KEY  vendor_id = ls_agg-vendor_id
                  currency  = ls_agg-currency.

      IF sy-subrc = 0.
        ls_out-overdue_cnt = ls_ovd-overdue_cnt.
      ENDIF.

      IF ls_agg-currency = c_base_curr.
        ls_out-exch_rate  = 1.
        ls_out-amount_eur = ls_agg-total_amount.
      ELSE.
        READ TABLE lt_rates INTO DATA(ls_rate) WITH KEY quote_curr = ls_agg-currency.
        IF sy-subrc = 0 AND ls_rate-exch_rate > 0.
          ls_out-exch_rate  = ls_rate-exch_rate.
          ls_out-amount_eur = ls_agg-total_amount / ls_rate-exch_rate.
        ENDIF.
      ENDIF.

      IF ls_out-exch_rate IS INITIAL.
        ls_out-status_icon = c_icon_err.
        APPEND VALUE lvc_s_scol(
          fname = 'EXCH_RATE'
          color = VALUE #( col = c_col_red int = 1 inv = 0 )
        ) TO ls_out-t_color.
      ELSEIF ls_out-overdue_cnt > 0.
        ls_out-status_icon = c_icon_warn.
        APPEND VALUE lvc_s_scol(
          fname = 'OVERDUE_CNT'
          color = VALUE #( col = c_col_yellow int = 1 inv = 0 )
        ) TO ls_out-t_color.
      ELSE.
        ls_out-status_icon = c_icon_ok.
      ENDIF.

      APPEND ls_out TO mt_summary.
    ENDLOOP.

  ENDMETHOD.


  METHOD on_link_click.
    IF column <> 'VENDOR_ID'.
      RETURN.
    ENDIF.

    READ TABLE mt_summary INTO DATA(ls_row) INDEX row.
    IF sy-subrc <> 0.
      RETURN.
    ENDIF.

    SELECT invoice_id, vendor_id, invoice_date, due_date, amount, currency, status
      FROM ztb_ap_invoices
      WHERE vendor_id = @ls_row-vendor_id
        AND currency  = @ls_row-currency
        AND status    IN @mt_r_status
      ORDER BY due_date
      INTO TABLE @DATA(lt_detail).

    TRY.
        cl_salv_table=>factory(
          IMPORTING r_salv_table = DATA(lo_popup)
          CHANGING  t_table      = lt_detail ).

        DATA(lo_cols) = lo_popup->get_columns( ).
        lo_cols->set_optimize( abap_true ).
        lo_cols->get_column( 'INVOICE_ID' )->set_medium_text( 'Invoice ID' ).
        lo_cols->get_column( 'VENDOR_ID' )->set_medium_text( 'Vendor ID' ).
        lo_cols->get_column( 'STATUS' )->set_medium_text( 'Status' ).

        DATA(lo_amt) = lo_cols->get_column( 'AMOUNT' ).
        lo_amt->set_currency_column( 'CURRENCY' ).
        lo_amt->set_medium_text( 'Amount' ).

        DATA(lo_disp) = lo_popup->get_display_settings( ).
        lo_disp->set_striped_pattern( abap_true ).
        lo_disp->set_list_header( |Invoices: { ls_row-vendor_name } ({ ls_row-currency })| ).

        lo_popup->set_screen_popup(
          start_column = 10
          end_column   = 115
          start_line   = 5
          end_line     = 18 ).

        lo_popup->display( ).

      CATCH cx_salv_error INTO DATA(lx_err).
        MESSAGE lx_err->get_text( ) TYPE 'I'.
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
