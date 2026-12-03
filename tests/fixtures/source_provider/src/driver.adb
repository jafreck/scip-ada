with cAFÉ.éTAGE;
with CAFÉ.bOÎTE;
procedure Check_Mapping is
   package Box is new café.boîte (Integer);
   Result : Integer := CaFÉ.ÉtAgE.Read_Value;
begin
   Result := café.Adjust (Result);
   Box.Value := Result;
end Check_Mapping;
