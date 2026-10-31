-- Le fournisseur renomme la colonne des montants : amount devient amount_cents.
alter table raw.payments rename column amount to amount_cents;
