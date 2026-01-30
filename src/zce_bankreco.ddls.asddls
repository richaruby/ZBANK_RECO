@ObjectModel: {
query: {
   implementedBy: 'ABAP:ZCL_CUST_BANK_RECO'
}
}
@UI:{
    headerInfo:{
    typeName: 'Customer Ledger Summary print',
    typeNamePlural: 'Customer Ledger Summary print' }

    }
define custom entity ZCE_BANKRECO
{
    
      @UI                : {
      identification     : [{ position: 10 }],
      selectionField     : [{ position: 10 }],
      lineItem           : [{ position: 10 }] }

     @EndUserText.label : 'Company Code'
      @Consumption.filter: { mandatory:true }
      @Consumption.valueHelpDefinition: [
            { entity     :  { name:    'I_CompanyCode',
                         element: 'CompanyCode' }
            }]
  key Companycode        : bukrs;


      @UI                : {
      identification     : [{ position: 20 }],
      selectionField     : [{ position: 20 }], //for selecting parameters, adapt filters 
      lineItem           : [{ position: 20 }] }
      @EndUserText.label : 'From Date'
      @Consumption.filter: { mandatory:true }
      From_dt            : abap.dats;
      @UI                : {
      identification     : [{ position: 30 }],
      selectionField     : [{ position: 30 }], 
      lineItem           : [{ position: 30 }] }
      @EndUserText.label : 'To Date'
      @Consumption.filter: { mandatory:true }
      To_dt              : abap.dats;
//      AccountingDocument : belnr_d;

     @UI                : {
      identification     : [{ position: 40 }],
      selectionField     : [{ position: 40 }],
      lineItem           : [{ position: 40 }] }
      @EndUserText.label : 'Customer'
//      @Consumption.filter: { mandatory:true }
      @Consumption.valueHelpDefinition: [
            { entity     :  { name:    'I_BusinessPartner',
                         element: 'BusinessPartner' }
            }]
      kunnr              : kunnr;
      @UI.hidden         : true
      FiscalYear         : gjahr;
//      @UI.hidden         : true
//      LedgerGLLineItem   : abap.char(10);

      @UI.hidden         : true
      Base64             : abap.string(0);
}
