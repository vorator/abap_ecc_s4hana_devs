CLASS zcl_person_manager DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES: BEGIN OF ty_person,
             nif        TYPE zde_pers_nif,
             first_name TYPE zde_pers_fname,
             last_name  TYPE zde_pers_lname,
             address    TYPE zde_pers_addr,
             contact    TYPE zde_pers_contact,
           END OF ty_person.

    CONSTANTS:
      gc_err_validation   TYPE string VALUE 'VALIDATION',
      gc_err_duplicate    TYPE string VALUE 'DUPLICATE',
      gc_err_locked       TYPE string VALUE 'LOCKED',
      gc_err_db           TYPE string VALUE 'DB_ERROR'.

    METHODS get_person
      IMPORTING
        iv_nif    TYPE zde_pers_nif
      EXPORTING
        es_person TYPE ty_person
        ev_found  TYPE abap_bool.

    METHODS create_person
      IMPORTING
        is_person TYPE ty_person
      EXPORTING
        ev_success    TYPE abap_bool
        ev_error_code TYPE string
        ev_message    TYPE string.

  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS ZCL_PERSON_MANAGER IMPLEMENTATION.


  METHOD create_person.

    DATA: ls_db_person  TYPE ztb_person,
          lv_exists     TYPE zde_pers_nif.

    CLEAR: ev_success, ev_error_code, ev_message.

    " checks if the business conditions are met: mandatory fields
    IF is_person-nif IS INITIAL OR is_person-first_name IS INITIAL OR is_person-last_name IS INITIAL.
      ev_success = abap_false.
      ev_error_code = gc_err_validation.
      ev_message = 'Mandatory fieds missing (NIF, first name and last name).'.
      RETURN.
    ENDIF.

    " checks if the business conditions are met: NIF with 9 digits
    IF strlen( is_person-nif ) <> 9 OR is_person-nif(1) = '0'.
      ev_success = abap_false.
      ev_error_code = gc_err_validation.
      ev_message = 'The NIF field must have exacly 9 numbers.'.
      RETURN.
    ENDIF.

    " exlusive lock using the NIF field
    CALL FUNCTION 'ENQUEUE_EZ_PERSON'
      EXPORTING
        mode_ztb_person = 'E'
        mandt           = sy-mandt
        nif             = is_person-nif
      EXCEPTIONS
        foreign_lock    = 1
        system_failure  = 2
        OTHERS          = 3.

    " checks id the lock was successful
    IF sy-subrc <> 0.
      ev_success = abap_false.
      ev_error_code = gc_err_locked.
      ev_message = 'Register temporarily locked by another user.'.
      RETURN.
    ENDIF.

    " checks if there is an entry with the same nif
    SELECT SINGLE nif
      FROM ztb_person
      WHERE nif = @is_person-nif
      INTO @lv_exists.

    " if found, unlocks
    IF sy-subrc = 0.
      CALL FUNCTION 'DEQUEUE_EZ_PERSON'
        EXPORTING
           mode_ztb_person = 'E'
           mandt           = sy-mandt
           nif             = is_person-nif

      ev_success = abap_false.
      ev_error_code = gc_err_duplicate.
      ev_message = |There is already a person with nif { is_person-nif }.|.
      RETURN.
    ENDIF.

    " maps and inserts the new person
    ls_db_person = CORRESPONDING #( is_person ).
    ls_db_person-mandt = sy-mandt.
    INSERT ztb_person FROM ls_db_person.

    " validates and commits/rollback
    IF sy-subrc = 0.
      COMMIT WORK AND WAIT.
      ev_success = abap_true.
      ev_message = |Person wit nif { is_person-nif } inserted.|.
    ELSE.
      ROLLBACK WORK.
      ev_success    = abap_false.
      ev_error_code = gc_err_db.
      ev_message    = 'Error when saving into the database.'.
    ENDIF.

    " always unlocks, despite the result
    CALL FUNCTION 'DEQUEUE_EZ_PERSON'
        EXPORTING
           mode_ztb_person = 'E'
           mandt           = sy-mandt
           nif             = is_person-nif.

  ENDMETHOD.


  METHOD get_person.
    CLEAR: es_person, ev_found.

    IF iv_nif IS INITIAL.
      ev_found = abap_false.
      RETURN.
    ENDIF.

    SELECT SINGLE nif, first_name, last_name, address, contact
      FROM ztb_person
      WHERE nif = @iv_nif
      INTO @es_person.

    IF sy-subrc = 0.
      ev_found = abap_true.
    ELSE.
      ev_found = abap_false.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
