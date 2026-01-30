CLASS zcl_cust_bankreco_print DEFINITION
  PUBLIC
  FINAL
  CREATE PUBLIC .

  PUBLIC SECTION.

    TYPES : BEGIN OF ty_contents ,
              date        TYPE string,
              particulars TYPE string,
              inst_no     TYPE string,
              inst_date   TYPE string,
              bank_date   TYPE string,
              deposit     TYPE string,
              withdrawal  TYPE string,
            END OF ty_contents.

    DATA : lt_contents TYPE TABLE OF ty_contents,
           ls_contents TYPE ty_contents,
           gs_data     TYPE zdb_bank_reco.



    DATA : lv_coco     TYPE string,
           lv_address  TYPE string,
           lv_street   TYPE string,
           lv_street3  TYPE string,
           lv_cityname TYPE string,
           lv_udyam    TYPE string,
           lv_cin      TYPE string,
           lv_bank     TYPE string,
           lv_fr_dt    TYPE string,
           lv_to_dt    TYPE string,
           lv_xml      TYPE string.

    METHODS get_pdf_64
      IMPORTING
*                VALUE(io_koart)       TYPE koart
                VALUE(io_companycode) TYPE  bukrs
                VALUE(io_kunnr)       TYPE  kunnr
                VALUE(io_from_dt)     TYPE datum
                VALUE(io_to_dt)       TYPE datum
      RETURNING VALUE(pdf_64)         TYPE string .

  PROTECTED SECTION.
  PRIVATE SECTION.
    METHODS get_month_text
      IMPORTING iv_date         TYPE datum
      RETURNING VALUE(rv_month) TYPE string.

ENDCLASS.



CLASS zcl_cust_bankreco_print IMPLEMENTATION.

  METHOD get_pdf_64.

    " 1. Fetch Company Name and Address ID

    SELECT SINGLE
           companycodename,
           addressid
      FROM i_companycode WITH PRIVILEGED ACCESS
      WHERE companycode = @io_companycode
      INTO (@lv_coco, @DATA(lv_addr_id)).

    " 2. Use I_Address_2 (The permitted replacement)
    SELECT SINGLE cityname, streetname, StreetPrefixName2
      FROM i_address_2 WITH PRIVILEGED ACCESS
      WHERE addressid = @lv_addr_id
      INTO (@lv_cityname, @lv_street, @lv_street3).

    " 3. Combine them for your header address
    lv_address = lv_street && ', ' && lv_cityname.

    " 4. Fetch Bank Name

    SELECT housebank FROM i_accountingdocumentjournal
    WHERE companycode = @io_companycode
    INTO TABLE @DATA(lt_housebank).

    SELECT * FROM i_housebank WITH PRIVILEGED ACCESS
    FOR ALL ENTRIES IN @lt_housebank
    WHERE housebank = @lt_housebank-housebank
    INTO TABLE @DATA(lt_bank_details).


    IF lt_bank_details IS NOT INITIAL.
      SELECT * FROM i_bank_2 WITH PRIVILEGED ACCESS
      FOR ALL ENTRIES IN @lt_bank_details
      WHERE bankinternalid = @lt_bank_details-bankinternalid
      INTO TABLE @DATA(lt_final_bank).
    ENDIF.

    " FIX: Read the first available bank detail entry
    READ TABLE lt_bank_details INTO DATA(lwa_bank_details) INDEX 1.

    IF sy-subrc = 0.
      " FIX: Read the final bank name using the ID from the previous work area
      READ TABLE lt_final_bank INTO DATA(lwa_final_bank)
        WITH KEY BankInternalID = lwa_bank_details-BankInternalID.

      IF sy-subrc = 0.
        lv_bank = lwa_final_bank-BankName. " Assign the result to your public variable
      ENDIF.
    ENDIF.

    lv_fr_dt = |{ io_from_dt+6(2) }-{ me->get_month_text( io_from_dt ) }-{ io_from_dt+0(4) }|.
    lv_to_dt = |{ io_to_dt+6(2) }-{ me->get_month_text( io_to_dt ) }-{ io_to_dt+0(4) }|.
    IF io_kunnr IS NOT INITIAL.
      SELECT
          PostingDate                             ,
          DocumentItemText                        ,
          AccountingDocument                      ,
          AssetValueDate                          ,
          DebitAmountInCoCodeCrcy                 ,
          CreditAmountInCoCodeCrcy
        FROM I_AccountingDocumentJournal WITH PRIVILEGED ACCESS
        WHERE CompanyCode = @io_companycode
          AND PostingDate BETWEEN @io_from_dt AND @io_to_dt
          AND Customer = @io_kunnr
        INTO  TABLE @DATA(lt_raw_data).
    ELSE.
      SELECT
     PostingDate                             ,
     DocumentItemText                        ,
     AccountingDocument                      ,
     AssetValueDate                          ,
     DebitAmountInCoCodeCrcy                 ,
     CreditAmountInCoCodeCrcy
       FROM I_AccountingDocumentJournal WITH PRIVILEGED ACCESS
       WHERE CompanyCode = @io_companycode
         AND PostingDate BETWEEN @io_from_dt AND @io_to_dt
*         AND Customer = @io_kunnr
       INTO  TABLE @lt_raw_data.
    ENDIF.


    CLEAR lt_contents.

    LOOP AT lt_raw_data INTO DATA(ls_raw).
      CLEAR ls_contents.

      " Date Formatting (e.g., 17-Aug-25)

IF ls_raw-PostingDate IS NOT INITIAL AND ls_raw-PostingDate NE '00000000'.
    DATA(lv_m_txt) = me->get_month_text( ls_raw-PostingDate ).
    ls_contents-date = |{ ls_raw-PostingDate+6(2) }-{ lv_m_txt }-{ ls_raw-PostingDate+2(2) }|.
     ls_contents-inst_date = |{ ls_raw-PostingDate+6(2) }-{ lv_m_txt }-{ ls_raw-PostingDate+2(2) }|.
ELSE.
    ls_contents-date = ''.
    ls_contents-inst_date = ''.
ENDIF.


*IF ls_raw-PostingDate IS NOT INITIAL AND ls_raw-PostingDate NE '00000000'.
*    DATA(lv_m_txt1) = me->get_month_text( ls_raw-PostingDate ).
*
*ELSE.
*
*ENDIF.


IF ls_raw-AssetValueDate IS NOT INITIAL AND ls_raw-AssetValueDate NE '00000000'.
    DATA(lv_m_txt2) = me->get_month_text( ls_raw-AssetValueDate ).
    ls_contents-bank_date = |{ ls_raw-AssetValueDate+6(2) }-{ lv_m_txt2 }-{ ls_raw-AssetValueDate+2(2) }|.
ELSE.
    ls_contents-bank_date = ''.
ENDIF.

*      DATA(lv_m_txt) = me->get_month_text( ls_raw-PostingDate ).
*      ls_contents-date = |{ ls_raw-PostingDate+6(2) }-{ lv_m_txt }-{ ls_raw-PostingDate+2(2) }|.
*
*      DATA(lv_m_txt1) = me->get_month_text( ls_raw-PostingDate ).
*      ls_contents-inst_date = |{ ls_raw-PostingDate+6(2) }-{ lv_m_txt1 }-{ ls_raw-PostingDate+2(2) }|.
*
**      DATA(lv_m_txt2) = me->get_month_text( ls_raw-AssetValueDate ).
**      ls_contents-bank_date = |{ ls_raw-AssetValueDate+6(2) }-{ lv_m_txt2 }-{ ls_raw-AssetValueDate+2(2) }|.

      "Dates -> string
*  ls_contents-date      = |{ ls_raw-date      DATE = USER }|.
*  ls_contents-inst_date = |{ ls_raw-inst_date DATE = USER }|.
*  ls_contents-bank_date = |{ ls_raw-bank_date DATE = USER }|.

      "Text
      ls_contents-particulars = ls_raw-DocumentItemText.
      ls_contents-inst_no     = ls_raw-AccountingDocument.

      "Amounts -> string
      IF ls_raw-DebitAmountInCoCodeCrcy IS NOT INITIAL.
        ls_contents-deposit = |{ ls_raw-DebitAmountInCoCodeCrcy }|.
      ENDIF.

      IF ls_raw-CreditAmountInCoCodeCrcy IS NOT INITIAL.
        ls_contents-withdrawal = |{ ls_raw-CreditAmountInCoCodeCrcy }|.
      ENDIF.

      APPEND ls_contents TO lt_contents.
    ENDLOOP.

    " Variables for your dynamic values
    DATA(lv_xml_header) =
      |<form1>| &&
      |  <MainBody>| &&
      |    <HeaderSubF>| &&
      |      <CompName>{ escape( val = lv_coco format = cl_abap_format=>e_xml_text ) }</CompName>| &&
      |      <Address>{ escape( val = lv_address format = cl_abap_format=>e_xml_text ) }</Address>| &&
      |      <UDYAM>{ escape( val = lv_udyam format = cl_abap_format=>e_xml_text ) }</UDYAM>| &&
      |      <CIN>{ escape( val = lv_street3 format = cl_abap_format=>e_xml_text ) }</CIN>| &&
      |      <Bank>{ escape( val = lv_bank format = cl_abap_format=>e_xml_text ) }</Bank>| &&
      |      <BankRecon>Bank Reconciliation Statement</BankRecon>| &&
      |      <FrDate>{ lv_fr_dt }</FrDate>| &&
      |      <ToDate>{ lv_to_dt }</ToDate>| &&
      |    </HeaderSubF>| &&
      |    <AboveContentsSubF>| &&
      |      <ToDate>{ lv_to_dt }</ToDate>| &&
      |    </AboveContentsSubF>| &&
      |    <Contents>| &&
      |      <Table1>| &&
      |        <HeaderRow/>| &&
      |        <Row1/>|.

    " Loop to append table rows
    DATA(lv_xml_contents) = ``.
    LOOP AT lt_contents INTO DATA(ls_row).
      lv_xml_contents = lv_xml_contents &&
         |        <Row2>| &&
         |          <Cell1>{ ls_row-date }</Cell1>| &&
         |          <Cell2>{ escape( val = ls_row-particulars format = cl_abap_format=>e_xml_text ) }</Cell2>| &&
         |          <Cell3>{ escape( val = ls_row-inst_no format = cl_abap_format=>e_xml_text ) }</Cell3>| &&
         |          <Cell4>{ ls_row-inst_date }</Cell4>| &&
         |          <Cell5>{ ls_row-bank_date }</Cell5>| &&
         |          <Cell6>{ ls_row-deposit }</Cell6>| &&
         |          <Cell7>{ ls_row-withdrawal }</Cell7>| &&
         |        </Row2>|.
    ENDLOOP.

    " Closing tags
    DATA(lv_xml_footer) =
      |      </Table1>| &&
      |    </Contents>| &&
      |    <ContinuedSubF/>| &&
      |  </MainBody>| &&
      |</form1>|.

    lv_xml = lv_xml_header && lv_xml_contents && lv_xml_footer.

    CALL METHOD zadobe_call=>getpdf
      EXPORTING
        template = 'ZBANK_REC/ZBANK_REC'     "<-write your template and schema name
        xmldata  = lv_xml
      RECEIVING
        result   = DATA(lv_result).

    IF lv_result IS NOT INITIAL.
      pdf_64 = lv_result.
      gs_data-companycode = io_companycode .
      gs_data-kunnr = io_kunnr  .
*      gs_data-koart = io_koart .
      gs_data-from_dt = io_from_dt.
      gs_data-to_dt = io_to_dt .
      gs_data-base64 = pdf_64.
    ENDIF.

    delete from zdb_bank_reco where companycode = @io_companycode .
    MODIFY zdb_bank_reco FROM @gs_data.

  ENDMETHOD.



  METHOD get_month_text.
    CASE iv_date+4(2).
      WHEN '01'. rv_month = 'Jan'.
      WHEN '02'. rv_month = 'Feb'.
      WHEN '03'. rv_month = 'Mar'.
      WHEN '04'. rv_month = 'Apr'.
      WHEN '05'. rv_month = 'May'.
      WHEN '06'. rv_month = 'Jun'.
      WHEN '07'. rv_month = 'Jul'.
      WHEN '08'. rv_month = 'Aug'.
      WHEN '09'. rv_month = 'Sep'.
      WHEN '10'. rv_month = 'Oct'.
      WHEN '11'. rv_month = 'Nov'.
      WHEN '12'. rv_month = 'Dec'.
*      WHEN OTHERS. rv_month = '???'.
    ENDCASE.


  ENDMETHOD.
ENDCLASS.
