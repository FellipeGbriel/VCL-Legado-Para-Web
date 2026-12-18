object MastData: TMastData
  OnCreate = DataModuleCreate
  Left = 226
  Top = 94
  Height = 337
  Width = 409
  object Database: TFDConnection
    ConnectionName = 'MAST'
    LoginPrompt = False
    Params.Strings = (
      'DriverID=SQLite'
      'LockingMode=Normal'
      'OpenMode=ReadWrite'
      'DateTimeFormat=String')
    TxOptions.Isolation = xiDirtyRead
    Left = 324
    Top = 252
  end
  object NextCust: TFDTable
    ConnectionName = 'MAST'
    TableName = 'NEXTCUST'
    Left = 156
    Top = 60
    object NextCustNewCust: TIntegerField
      FieldName = 'NewCust'
    end
  end
  object Parts: TFDTable
    CachedUpdates = True
    BeforeOpen = PartsBeforeOpen
    OnCalcFields = PartsCalcFields
    OnUpdateError = EditUpdateError
    ConnectionName = 'MAST'
    TableName = 'PARTS'
    Left = 20
    Top = 157
    object PartsPartNo: TIntegerField
      Alignment = taLeftJustify
      DisplayWidth = 8
      FieldName = 'PartNo'
      Required = True
    end
    object PartsDescription: TStringField
      DisplayWidth = 21
      FieldName = 'Description'
      Required = True
      Size = 30
    end
    object PartsVendorNo: TIntegerField
      DisplayWidth = 9
      FieldName = 'VendorNo'
    end
    object PartsOnHand: TIntegerField
      DisplayWidth = 9
      FieldName = 'OnHand'
    end
    object PartsOnOrder: TIntegerField
      DisplayWidth = 10
      FieldName = 'OnOrder'
    end
    object PartsBackOrd: TBooleanField
      DisplayWidth = 9
      FieldName = 'BackOrd'
      DisplayValues = 'Yes;No'
      Calculated = True
    end
    object PartsCost: TCurrencyField
      DisplayWidth = 12
      FieldName = 'Cost'
    end
    object PartsListPrice: TCurrencyField
      DisplayWidth = 12
      FieldName = 'ListPrice'
    end
  end
  object PartsSource: TDataSource
    DataSet = Parts
    Left = 88
    Top = 157
  end
  object PartsQuery: TFDQuery
    OnCalcFields = PartsQueryCalcFields
    ConnectionName = 'MAST'
    SQL.Strings = (
      'select * from parts'
      ' where (parts.OnOrder > parts.OnHand)'
      '')
    Left = 156
    Top = 157
    object PartsQueryPartNo: TIntegerField
      Alignment = taLeftJustify
      DisplayWidth = 8
      FieldName = 'PartNo'
    end
    object PartsQueryDescription: TStringField
      DisplayWidth = 21
      FieldName = 'Description'
      Size = 30
    end
    object PartsQueryVendorNo: TIntegerField
      FieldName = 'VendorNo'
    end
    object PartsQueryOnHand: TIntegerField
      DisplayWidth = 9
      FieldName = 'OnHand'
    end
    object PartsQueryOnOrder: TIntegerField
      DisplayWidth = 10
      FieldName = 'OnOrder'
    end
    object PartsQueryBackOrd: TBooleanField
      DisplayWidth = 9
      FieldName = 'BackOrd'
      DisplayValues = 'Yes;No'
      Calculated = True
    end
    object PartsQueryCost: TCurrencyField
      FieldName = 'Cost'
    end
    object PartsQueryListPrice: TCurrencyField
      FieldName = 'ListPrice'
    end
  end
  object VendorSource: TDataSource
    DataSet = Vendors
    Left = 90
    Top = 252
  end
  object Vendors: TFDTable
    ConnectionName = 'MAST'
    UpdateOptions.ReadOnly = True
    TableName = 'VENDORS'
    Left = 20
    Top = 252
  end
  object Orders: TFDTable
    CachedUpdates = True
    BeforeOpen = OrdersBeforeOpen
    BeforeClose = OrdersBeforeClose
    BeforeInsert = OrdersBeforeInsert
    BeforeEdit = OrdersBeforeEdit
    AfterPost = OrdersAfterPost
    BeforeCancel = OrdersBeforeCancel
    AfterCancel = OrdersAfterCancel
    BeforeDelete = OrdersBeforeDelete
    AfterDelete = OrdersAfterDelete
    OnCalcFields = OrdersCalcFields
    OnNewRecord = OrdersNewRecord
    ConnectionName = 'MAST'
    IndexFieldNames = 'OrderNo'
    TableName = 'ORDERS'
    Left = 20
    Top = 12
    object OrdersOrderNo: TIntegerField
      Alignment = taLeftJustify
      FieldName = 'OrderNo'
    end
    object OrdersCustNo: TIntegerField
      Alignment = taLeftJustify
      FieldName = 'CustNo'
      Required = True
      OnChange = OrdersCustNoChange
    end
    object OrdersSaleDate: TDateTimeField
      FieldName = 'SaleDate'
      OnValidate = OrdersSaleDateValidate
    end
    object OrdersShipDate: TDateTimeField
      FieldName = 'ShipDate'
    end
    object OrdersShipToContact: TStringField
      FieldName = 'ShipToContact'
    end
    object OrdersShipToAddr1: TStringField
      FieldName = 'ShipToAddr1'
      Size = 30
    end
    object OrdersShipToAddr2: TStringField
      FieldName = 'ShipToAddr2'
      Size = 30
    end
    object OrdersShipToCity: TStringField
      FieldName = 'ShipToCity'
      Size = 15
    end
    object OrdersShipToState: TStringField
      FieldName = 'ShipToState'
    end
    object OrdersShipToZip: TStringField
      FieldName = 'ShipToZip'
      Size = 10
    end
    object OrdersShipToCountry: TStringField
      FieldName = 'ShipToCountry'
    end
    object OrdersShipToPhone: TStringField
      FieldName = 'ShipToPhone'
      Size = 15
    end
    object OrdersShipVIA: TStringField
      FieldName = 'ShipVIA'
      Size = 7
    end
    object OrdersPO: TStringField
      FieldName = 'PO'
      Size = 15
    end
    object OrdersEmpNo: TIntegerField
      FieldName = 'EmpNo'
      Required = True
    end
    object OrdersTerms: TStringField
      FieldName = 'Terms'
      Size = 6
    end
    object OrdersPaymentMethod: TStringField
      FieldName = 'PaymentMethod'
      Size = 7
    end
    object OrdersItemsTotal: TCurrencyField
      FieldName = 'ItemsTotal'
    end
    object OrdersTaxRate: TFloatField
      FieldName = 'TaxRate'
      DisplayFormat = '0.00%;(0.00%);0%'
      MaxValue = 100
    end
    object OrdersTaxTotal: TCurrencyField
      FieldName = 'TaxTotal'
      Calculated = True
    end
    object OrdersFreight: TCurrencyField
      FieldName = 'Freight'
      OnValidate = OrdersFreightValidate
    end
    object OrdersAmountPaid: TCurrencyField
      FieldName = 'AmountPaid'
    end
    object OrdersAmountDue: TCurrencyField
      FieldName = 'AmountDue'
      Calculated = True
    end
    object OrdersSalesPerson: TStringField
      FieldName = 'SalesPerson'
      LookupDataSet = Emps
      LookupKeyFields = 'EmpNo'
      LookupResultField = 'FullName'
      KeyFields = 'EmpNo'
      Size = 40
      Lookup = True
    end
  end
  object OrdersSource: TDataSource
    DataSet = Orders
    Left = 86
    Top = 12
  end
  object CustByOrd: TFDTable
    ConnectionName = 'MAST'
    IndexFieldNames = 'CustNo'
    MasterFields = 'CustNo'
    MasterSource = OrdersSource
    UpdateOptions.ReadOnly = True
    TableName = 'CUSTOMER'
    Left = 20
    Top = 60
    object CustByOrdCustNo: TIntegerField
      FieldName = 'CustNo'
    end
    object CustByOrdCompany: TStringField
      FieldName = 'Company'
      Size = 30
    end
    object CustByOrdAddr1: TStringField
      FieldName = 'Addr1'
      Size = 30
    end
    object CustByOrdAddr2: TStringField
      FieldName = 'Addr2'
      Size = 30
    end
    object CustByOrdCity: TStringField
      FieldName = 'City'
      Size = 15
    end
    object CustByOrdState: TStringField
      FieldName = 'State'
    end
    object CustByOrdZip: TStringField
      FieldName = 'Zip'
      Size = 10
    end
    object CustByOrdCountry: TStringField
      FieldName = 'Country'
    end
    object CustByOrdPhone: TStringField
      FieldName = 'Phone'
      Size = 15
    end
    object CustByOrdFAX: TStringField
      FieldName = 'FAX'
      Size = 15
    end
    object CustByOrdTaxRate: TFloatField
      FieldName = 'TaxRate'
    end
    object CustByOrdContact: TStringField
      FieldName = 'Contact'
    end
    object CustByOrdLastInvoiceDate: TDateTimeField
      FieldName = 'LastInvoiceDate'
    end
  end
  object CustByOrdSrc: TDataSource
    DataSet = CustByOrd
    Left = 86
    Top = 60
  end
  object Items: TFDTable
    CachedUpdates = True
    BeforeOpen = ItemsBeforeOpen
    BeforeInsert = EnsureOrdersEdit
    BeforeEdit = ItemsBeforeEdit
    BeforePost = ItemsBeforePost
    AfterPost = ItemsAfterPost
    BeforeDelete = EnsureOrdersEdit
    AfterDelete = ItemsAfterDelete
    OnCalcFields = ItemsCalcFields
    OnNewRecord = ItemsNewRecord
    ConnectionName = 'MAST'
    IndexFieldNames = 'OrderNo'
    MasterFields = 'OrderNo'
    MasterSource = OrdersSource
    TableName = 'ITEMS'
    Left = 20
    Top = 108
    object ItemsItemNo: TIntegerField
      FieldName = 'ItemNo'
      Visible = False
    end
    object ItemsOrderNo: TIntegerField
      FieldName = 'OrderNo'
      Visible = False
    end
    object ItemsPartNo: TIntegerField
      FieldName = 'PartNo'
      OnValidate = ItemsPartNoValidate
    end
    object ItemsDescription: TStringField
      DisplayWidth = 28
      FieldName = 'Description'
      LookupDataSet = Parts
      LookupKeyFields = 'PartNo'
      LookupResultField = 'Description'
      KeyFields = 'PartNo'
      ReadOnly = True
      Size = 30
      Lookup = True
    end
    object ItemsSellPrice: TCurrencyField
      DisplayWidth = 9
      FieldName = 'SellPrice'
      LookupDataSet = Parts
      LookupKeyFields = 'PartNo'
      LookupResultField = 'ListPrice'
      KeyFields = 'PartNo'
      Lookup = True
    end
    object ItemsQty: TIntegerField
      DisplayWidth = 5
      FieldName = 'Qty'
      OnValidate = ItemsQtyValidate
    end
    object ItemsDiscount: TFloatField
      DisplayWidth = 7
      FieldName = 'Discount'
      DisplayFormat = '0.00%'
      MaxValue = 100
    end
    object ItemsExtPrice: TCurrencyField
      DisplayWidth = 10
      FieldName = 'ExtPrice'
      Calculated = True
    end
  end
  object ItemsSource: TDataSource
    DataSet = Items
    Left = 86
    Top = 108
  end
  object NextOrd: TFDTable
    ConnectionName = 'MAST'
    TableName = 'NEXTORD'
    Left = 155
    Top = 12
    object NextOrdNewKey: TIntegerField
      FieldName = 'NewKey'
    end
  end
  object Emps: TFDTable
    OnCalcFields = EmpsCalcFields
    FetchOptions.CursorKind = ckStatic
    ConnectionName = 'MAST'
    IndexFieldNames = 'EmpNo'
    UpdateOptions.ReadOnly = True
    TableName = 'EMPLOYEE'
    Left = 20
    Top = 204
    object EmpsEmpNo: TIntegerField
      FieldName = 'EmpNo'
    end
    object EmpsFullName: TStringField
      FieldName = 'FullName'
      Calculated = True
    end
    object EmpsLastName: TStringField
      FieldName = 'LastName'
    end
    object EmpsFirstName: TStringField
      FieldName = 'FirstName'
      Size = 15
    end
    object EmpsPhoneExt: TStringField
      FieldName = 'PhoneExt'
      Size = 4
    end
    object EmpsHireDate: TDateTimeField
      FieldName = 'HireDate'
    end
    object EmpsSalary: TFloatField
      FieldName = 'Salary'
    end
  end
  object EmpsSource: TDataSource
    DataSet = Emps
    Left = 89
    Top = 204
  end
  object LastItemQuery: TFDQuery
    ConnectionName = 'MAST'
    MasterSource = OrdersSource
    SQL.Strings = (
      'select max(ItemNo)  from Items'
      '  where OrderNo = :OrderNo')
    ParamData = <
      item
        Name = 'OrderNo'
        DataType = ftInteger
        ParamType = ptInput
      end>
    Left = 155
    Top = 108
  end
  object Cust: TFDTable
    CachedUpdates = True
    BeforeOpen = CustBeforeOpen
    BeforePost = CustBeforePost
    OnUpdateError = EditUpdateError
    ConnectionName = 'MAST'
    TableName = 'CUSTOMER'
    Left = 236
    Top = 13
    object CustCustNo: TIntegerField
      Alignment = taLeftJustify
      DisplayWidth = 6
      FieldName = 'CustNo'
    end
    object CustCompany: TStringField
      DisplayWidth = 26
      FieldName = 'Company'
      Required = True
      Size = 30
    end
    object CustPhone: TStringField
      DisplayWidth = 15
      FieldName = 'Phone'
      Size = 15
    end
    object CustLastInvoiceDate: TDateTimeField
      DisplayLabel = 'LastInvoice'
      DisplayWidth = 10
      FieldName = 'LastInvoiceDate'
      DisplayFormat = 'DDDDD'
    end
    object CustAddr1: TStringField
      FieldName = 'Addr1'
      Size = 30
    end
    object CustAddr2: TStringField
      FieldName = 'Addr2'
      Size = 30
    end
    object CustCity: TStringField
      FieldName = 'City'
      Size = 15
    end
    object CustState: TStringField
      FieldName = 'State'
    end
    object CustZip: TStringField
      FieldName = 'Zip'
      Size = 10
    end
    object CustCountry: TStringField
      FieldName = 'Country'
    end
    object CustFAX: TStringField
      FieldName = 'FAX'
      Size = 15
    end
    object CustTaxRate: TFloatField
      FieldName = 'TaxRate'
    end
    object CustContact: TStringField
      FieldName = 'Contact'
    end
  end
  object CustSource: TDataSource
    DataSet = Cust
    Left = 312
    Top = 13
  end
  object CustQuery: TFDQuery
    ConnectionName = 'MAST'
    SQL.Strings = (
      'select Customer.CustNo, Customer.Company, '
      '         Customer.LastInvoiceDate, Customer.Phone '
      '  from customer'
      '  where '
      '    (customer.LastInvoiceDate >= :FromDate) and'
      '    (customer.LastInvoiceDate <= :ToDate)')
    ParamData = <
      item
        Name = 'FromDate'
        DataType = ftDateTime
        ParamType = ptInput
      end
      item
        Name = 'ToDate'
        DataType = ftDateTime
        ParamType = ptInput
      end>
    Left = 236
    Top = 61
    object CustQueryCustNo: TIntegerField
      Alignment = taLeftJustify
      DisplayWidth = 6
      FieldName = 'CustNo'
    end
    object CustQueryCompany: TStringField
      DisplayWidth = 26
      FieldName = 'Company'
      Size = 30
    end
    object CustQueryPhone: TStringField
      DisplayWidth = 15
      FieldName = 'Phone'
      Size = 15
    end
    object CustQueryLastInvoiceDate: TDateTimeField
      DisplayLabel = 'LastInvoice'
      DisplayWidth = 10
      FieldName = 'LastInvoiceDate'
      DisplayFormat = 'DDDDD'
    end
  end
  object OrdByCustSrc: TDataSource
    DataSet = OrdByCust
    Left = 312
    Top = 108
  end
  object OrdByCust: TFDTable
    OnCalcFields = OrdByCustCalcFields
    ConnectionName = 'MAST'
    IndexFieldNames = 'CUSTNO'
    MasterFields = 'CUSTNO'
    MasterSource = CustMasterSrc
    UpdateOptions.ReadOnly = True
    TableName = 'ORDERS'
    Left = 236
    Top = 108
    object OrdByCustOrderNo: TIntegerField
      Alignment = taLeftJustify
      DisplayWidth = 10
      FieldName = 'OrderNo'
    end
    object OrdByCustCustNo: TIntegerField
      FieldName = 'CustNo'
      Visible = False
    end
    object OrdByCustSaleDate: TDateTimeField
      DisplayWidth = 9
      FieldName = 'SaleDate'
      DisplayFormat = 'DDDDD'
    end
    object OrdByCustShipDate: TDateTimeField
      DisplayWidth = 9
      FieldName = 'ShipDate'
      DisplayFormat = 'DDDDD'
    end
    object OrdByCustItemsTotal: TCurrencyField
      FieldName = 'ItemsTotal'
      Visible = False
    end
    object OrdByCustTaxRate: TFloatField
      FieldName = 'TaxRate'
      Visible = False
    end
    object OrdByCustFreight: TCurrencyField
      FieldName = 'Freight'
      Visible = False
    end
    object OrdByCustAmountPaid: TCurrencyField
      DisplayWidth = 14
      FieldName = 'AmountPaid'
    end
    object OrdByCustAmountDue: TCurrencyField
      DisplayWidth = 14
      FieldName = 'AmountDue'
      Calculated = True
    end
  end
  object CustMasterSrc: TDataSource
    DataSet = Cust
    Left = 312
    Top = 60
  end
  object CustByComp: TFDTable
    ConnectionName = 'MAST'
    IndexFieldNames = 'Company'
    TableName = 'CUSTOMER'
    Left = 236
    Top = 156
  end
  object CustByCompSrc: TDataSource
    DataSet = CustByComp
    Left = 312
    Top = 156
  end
  object CustByLastInvQuery: TFDQuery
    ConnectionName = 'MAST'
    SQL.Strings = (
      'select * from customer'
      'order by'
      'LastInvoiceDate DESC')
    Left = 240
    Top = 208
    object CustByLastInvQueryCustNo: TIntegerField
      FieldName = 'CustNo'
    end
    object CustByLastInvQueryCompany: TStringField
      FieldName = 'Company'
      Size = 30
    end
    object CustByLastInvQueryAddr1: TStringField
      FieldName = 'Addr1'
      Size = 30
    end
    object CustByLastInvQueryAddr2: TStringField
      FieldName = 'Addr2'
      Size = 30
    end
    object CustByLastInvQueryCity: TStringField
      FieldName = 'City'
      Size = 15
    end
    object CustByLastInvQueryState: TStringField
      FieldName = 'State'
    end
    object CustByLastInvQueryZip: TStringField
      FieldName = 'Zip'
      Size = 10
    end
    object CustByLastInvQueryCountry: TStringField
      FieldName = 'Country'
    end
    object CustByLastInvQueryPhone: TStringField
      FieldName = 'Phone'
      Size = 15
    end
    object CustByLastInvQueryFAX: TStringField
      FieldName = 'FAX'
      Size = 15
    end
    object CustByLastInvQueryTaxRate: TFloatField
      FieldName = 'TaxRate'
    end
    object CustByLastInvQueryContact: TStringField
      FieldName = 'Contact'
    end
    object CustByLastInvQueryLastInvoiceDate: TDateTimeField
      FieldName = 'LastInvoiceDate'
    end
  end
  object OrdersByDateQuery: TFDQuery
    ConnectionName = 'MAST'
    SQL.Strings = (
      'select * from orders'
      'where '
      '    (SaleDate >= :FromDate) and'
      '    (SaleDate <= :ToDate)'
      'order by '
      '  SaleDate')
    ParamData = <
      item
        Name = 'FromDate'
        DataType = ftDateTime
        ParamType = ptInput
      end
      item
        Name = 'ToDate'
        DataType = ftDateTime
        ParamType = ptInput
      end>
    Left = 240
    Top = 256
    object OrdersByDateQueryOrderNo: TIntegerField
      FieldName = 'OrderNo'
    end
    object OrdersByDateQueryCustNo: TIntegerField
      FieldName = 'CustNo'
    end
    object OrdersByDateQuerySaleDate: TDateTimeField
      FieldName = 'SaleDate'
    end
    object OrdersByDateQueryShipDate: TDateTimeField
      FieldName = 'ShipDate'
    end
    object OrdersByDateQueryEmpNo: TIntegerField
      FieldName = 'EmpNo'
    end
    object OrdersByDateQueryShipToContact: TStringField
      FieldName = 'ShipToContact'
    end
    object OrdersByDateQueryShipToAddr1: TStringField
      FieldName = 'ShipToAddr1'
      Size = 30
    end
    object OrdersByDateQueryShipToAddr2: TStringField
      FieldName = 'ShipToAddr2'
      Size = 30
    end
    object OrdersByDateQueryShipToCity: TStringField
      FieldName = 'ShipToCity'
      Size = 15
    end
    object OrdersByDateQueryShipToState: TStringField
      FieldName = 'ShipToState'
    end
    object OrdersByDateQueryShipToZip: TStringField
      FieldName = 'ShipToZip'
      Size = 10
    end
    object OrdersByDateQueryShipToCountry: TStringField
      FieldName = 'ShipToCountry'
    end
    object OrdersByDateQueryShipToPhone: TStringField
      FieldName = 'ShipToPhone'
      Size = 15
    end
    object OrdersByDateQueryShipVIA: TStringField
      FieldName = 'ShipVIA'
      Size = 7
    end
    object OrdersByDateQueryPO: TStringField
      FieldName = 'PO'
      Size = 15
    end
    object OrdersByDateQueryTerms: TStringField
      FieldName = 'Terms'
      Size = 6
    end
    object OrdersByDateQueryPaymentMethod: TStringField
      FieldName = 'PaymentMethod'
      Size = 7
    end
    object OrdersByDateQueryItemsTotal: TCurrencyField
      FieldName = 'ItemsTotal'
    end
    object OrdersByDateQueryTaxRate: TFloatField
      FieldName = 'TaxRate'
    end
    object OrdersByDateQueryFreight: TCurrencyField
      FieldName = 'Freight'
    end
    object OrdersByDateQueryAmountPaid: TCurrencyField
      FieldName = 'AmountPaid'
    end
    object OrdersByDateQueryCompany: TStringField
      FieldName = 'Company'
      LookupDataSet = Cust
      LookupKeyFields = 'CustNo'
      LookupResultField = 'Company'
      KeyFields = 'CustNo'
      Size = 40
      Lookup = True
    end
  end
end
