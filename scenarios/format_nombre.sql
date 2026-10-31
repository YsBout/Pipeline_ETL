-- Les montants arrivent avec un séparateur de milliers : 1000 devient « 1,000 ».
update raw.payments set amount = to_char(cast(amount as integer), 'FM999,999,999')
where cast(amount as integer) >= 1000;
