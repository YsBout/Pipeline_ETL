-- Un montant aberrant (saisie erronée) dépasse la précision du contrat de stg_payments,
-- numeric(10, 2) : moins de 100 millions.
update raw.payments set amount = '99999999999' where id = 9;
