FUNCTION Z_IDOC_INPUT_FX_RATES.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     VALUE(INPUT_METHOD) TYPE  BDWFAP_PAR-INPUTMETHD
*"     VALUE(MASS_PROCESSING) TYPE  BDWFAP_PAR-MASS_PROC
*"  EXPORTING
*"     VALUE(WORKFLOW_RESULT) TYPE  BDWF_PARAM-RESULT
*"     VALUE(APPLICATION_VARIABLE) TYPE  BDWF_PARAM-APPL_VAR
*"     VALUE(IN_UPDATE_TASK) TYPE  BDWFAP_PAR-UPDATETASK
*"     VALUE(CALL_TRANSACTION_DONE) TYPE  BDWFAP_PAR-CALLTRANS
*"  TABLES
*"      IDOC_CONTRL STRUCTURE  EDIDC
*"      IDOC_DATA STRUCTURE  EDIDD
*"      IDOC_STATUS STRUCTURE  BDIDOCSTAT
*"      RETURN_VARIABLES STRUCTURE  BDWFRETVAR
*"      SERIALIZATION_INFO STRUCTURE  BDI_SER
*"  EXCEPTIONS
*"      WRONG_FUNCTION_CALLED
*"----------------------------------------------------------------------

DATA:
    lt_data   TYPE zcl_idoc_fx_receiver=>tt_edidd,
    lt_status TYPE zcl_idoc_fx_receiver=>tt_status,
    lt_retvar TYPE zcl_idoc_fx_receiver=>tt_retvar,
    lv_result TYPE bdwf_param-result.

  CLEAR:
    workflow_result,
    application_variable,
    in_update_task,
    call_transaction_done.

  workflow_result = zcl_idoc_fx_receiver=>c_wf_result_ok.

  DATA(lo_receiver) = NEW zcl_idoc_fx_receiver( ).
  lt_data = idoc_data[].

  LOOP AT idoc_contrl INTO DATA(ls_control).
    IF ls_control-mestyp <> zcl_idoc_fx_receiver=>c_msg_type.
      RAISE wrong_function_called.
    ENDIF.

    lo_receiver->process_idoc(
      EXPORTING
        is_control         = ls_control
        it_data            = lt_data
      IMPORTING
        et_status          = lt_status
        et_return_vars     = lt_retvar
        ev_workflow_result = lv_result ).

    APPEND LINES OF lt_status TO idoc_status.
    APPEND LINES OF lt_retvar TO return_variables.

    IF lv_result <> zcl_idoc_fx_receiver=>c_wf_result_ok.
      workflow_result = lv_result.
    ENDIF.
  ENDLOOP.


ENDFUNCTION.
