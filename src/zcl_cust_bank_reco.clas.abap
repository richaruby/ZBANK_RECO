CLASS zcl_cust_bank_reco DEFINITION
PUBLIC
FINAL
CREATE PUBLIC .

  PUBLIC SECTION.
    DATA : lt_bankrec TYPE TABLE OF zdb_bank_reco,
           ls_bankrec TYPE zdb_bank_reco.
    INTERFACES if_rap_query_provider .
  PROTECTED SECTION.
  PRIVATE SECTION.
ENDCLASS.



CLASS zcl_cust_bank_reco IMPLEMENTATION.

  METHOD if_rap_query_provider~select.
    DATA(lv_top) = io_request->get_paging( )->get_page_size( ).
    DATA(lv_skip) = io_request->get_paging( )->get_offset( ).

    CLEAR: lt_bankrec, ls_bankrec.

    TRY.
        DATA(lt_filter_cond) = io_request->get_filter( )->get_as_ranges( ).
      CATCH cx_rap_query_filter_no_range.
    ENDTRY.

    " 1. Extract Filter Values
    DATA(lr_companycode) = VALUE #( lt_filter_cond[ name = 'COMPANYCODE' ]-range OPTIONAL ).
    DATA(lr_kunnr)       = VALUE #( lt_filter_cond[ name = 'KUNNR' ]-range OPTIONAL ).
    DATA(lr_fromdt)      = VALUE #( lt_filter_cond[ name = 'FROM_DT' ]-range OPTIONAL ).
    DATA(lr_todate)      = VALUE #( lt_filter_cond[ name = 'TO_DT' ]-range OPTIONAL ).

    READ TABLE lr_fromdt INTO DATA(ls_fromdt) INDEX 1.
    IF sy-subrc = 0 AND ls_fromdt-low NE '00000000'.
      ls_bankrec-from_dt = ls_fromdt-low.
    ENDIF.
    READ TABLE lr_todate INTO DATA(ls_todt) INDEX 1.
    IF sy-subrc = 0 AND ls_todt-low NE '00000000'.
      ls_bankrec-to_dt = ls_todt-low.
    ENDIF.
    READ TABLE lr_kunnr INTO DATA(ls_kunnr) INDEX 1.
    IF sy-subrc = 0 AND ls_kunnr-low IS NOT INITIAL.
      ls_bankrec-kunnr = ls_kunnr-low.
    ENDIF.
    READ TABLE lr_companycode INTO DATA(ls_coco) INDEX 1.
    IF sy-subrc = 0 AND ls_coco-low IS NOT INITIAL.
      ls_bankrec-companycode = ls_coco-low.
    ENDIF.

    " 2. Always fetch the database records first based on filters
    " This ensures lt_bankrec is NOT empty when Print Preview is hit
    IF ls_bankrec-companycode IS NOT INITIAL.
      SELECT * FROM zdb_bank_reco
        WHERE companycode = @ls_bankrec-companycode
          AND kunnr       = @ls_bankrec-kunnr
          AND from_dt     = @ls_bankrec-from_dt
          AND to_dt       = @ls_bankrec-to_dt
        INTO TABLE @lt_bankrec.
    ENDIF.

    " 3. Generate PDF only if mandatory filters are present
    IF ls_bankrec-companycode IS NOT INITIAL AND
       lr_fromdt IS NOT INITIAL AND
       lr_todate IS NOT INITIAL.

      DATA lo_pfd TYPE REF TO zcl_cust_bankreco_print.
      CREATE OBJECT lo_pfd.

      lo_pfd->get_pdf_64(
        EXPORTING
          io_companycode = ls_bankrec-companycode
          io_kunnr       = ls_bankrec-kunnr
          io_from_dt     = ls_bankrec-from_dt
          io_to_dt       = ls_bankrec-to_dt
        RECEIVING
          pdf_64         = DATA(pdf_64)
      ).

      " If the table was empty (new record), add the filter record
      IF lt_bankrec IS INITIAL.
        ls_bankrec-base64 = pdf_64.
        APPEND ls_bankrec TO lt_bankrec.
*      ELSE.
*        " If table has data, attach the PDF to every row
*        LOOP AT lt_bankrec ASSIGNING FIELD-SYMBOL(<ls_row>).
*          <ls_row>-base64 = pdf_64.
*        ENDLOOP.
      ENDIF.
      " 4. Send Response
      io_response->set_data( lt_bankrec ).

      IF io_request->is_total_numb_of_rec_requested( ).
        io_response->set_total_number_of_records( lines( lt_bankrec ) ).
      ENDIF.
    ELSE.
      SELECT SINGLE * FROM zdb_bank_reco
      WHERE companycode = @ls_bankrec-companycode
      INTO @DATA(wa_bankreco).

      ls_bankrec-base64 = wa_bankreco-base64.
      APPEND ls_bankrec TO lt_bankrec.

      " 4. Send Response
      io_response->set_data( lt_bankrec ).

      IF io_request->is_total_numb_of_rec_requested( ).
        io_response->set_total_number_of_records( lines( lt_bankrec ) ).
      ENDIF.
    ENDIF.



  ENDMETHOD.


ENDCLASS.
